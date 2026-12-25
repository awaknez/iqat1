# frozen_string_literal: true
# P-6-02: explicit, guarded production import. Never publishes or deletes records.
require "json"
require "optparse"

module PreexamProductionImport
  SERVICE_ID = "srv-chgdm6ik728sd6i901p0"
  BASIC = "preexam_2027_basic"
  PRACTICE = "preexam_2027_practice"
  EXPECTED = ((1..30).map { |n| [BASIC, format("PB%02d", n)] } +
              (1..5).map { |n| [PRACTICE, format("PP%02d", n)] }).freeze
  TOTAL_BLANKS = 174
  TOTAL_CHOICES = 540
  REQUIRED_MIGRATIONS = %w[20260920094000 20261213100038 20261220101247].freeze
  APPLY_CONFIRMATION = "REGISTER_PREEXAM_2027_35"
  LOCK_ID = 202712250035
  CHOICE_KEYS = %w[answer_group_key option_key choice content_blocks commentary commentary_blocks].freeze

  def self.check!(condition, message)
    raise RuntimeError, message unless condition
  end

  def self.equal!(actual, expected, context)
    check!(actual == expected, "#{context}: mismatch")
  end

  def self.options!
    options = { mode: :dry_run }
    modes = []
    args = ARGV.dup
    args.shift if args.first == "--"
    parser = OptionParser.new do |opts|
      opts.banner = "Usage: rails runner -e production script/import_preexam_materials_production.rb -- --expected-db DB --expected-host HOST --genre-id ID --level-id ID [--dry-run|--apply|--verify]"
      opts.on("--expected-db NAME") { |value| options[:db] = value }
      opts.on("--expected-host HOST") { |value| options[:host] = value }
      opts.on("--genre-id ID", Integer) { |value| options[:genre_id] = value }
      opts.on("--level-id ID", Integer) { |value| options[:level_id] = value }
      opts.on("--dry-run") { modes << :dry_run }
      opts.on("--apply") { modes << :apply }
      opts.on("--verify") { modes << :verify }
      opts.on("--confirm TOKEN") { |value| options[:confirm] = value }
      opts.on("--backup-name NAME") { |value| options[:backup] = value }
      opts.on("-h", "--help") { puts opts; exit 0 }
    end
    parser.parse!(args)
    check!(args.empty? && modes.size <= 1, "Choose exactly one mode and no positional arguments.")
    options[:mode] = modes.first || :dry_run
    check!(options[:db].is_a?(String) && !options[:db].strip.empty?, "--expected-db is required.")
    check!(options[:host].is_a?(String) && options[:host].match?(/\A[a-zA-Z0-9.-]+\z/),
           "--expected-host must contain only the independently confirmed hostname.")
    check!([options[:genre_id], options[:level_id]].all? { |n| n.is_a?(Integer) && n.positive? },
           "Existing genre and level IDs are required.")
    if options[:mode] == :apply
      equal!(options[:confirm], APPLY_CONFIRMATION, "Apply confirmation")
      check!(options[:backup].to_s.match?(/\Aiqat1_production_\d{8}_\d{6}\.dump\z/),
             "Provide the previously verified backup filename via --backup-name.")
    end
    options
  end

  def self.guard!(options)
    check!(Rails.env.production?, "Production environment required.")
    check!(ENV["RENDER"] == "true" && ENV["RENDER_SERVICE_ID"] == SERVICE_ID &&
           ENV["RENDER_SERVICE_TYPE"] == "web" && ENV["RENDER_GIT_BRANCH"] == "master" &&
           ENV["IS_PULL_REQUEST"] != "true", "Unexpected Render service or branch.")
    connection = ActiveRecord::Base.connection
    equal!(connection.adapter_name, "PostgreSQL", "Database adapter")
    config = ActiveRecord::Base.connection_db_config.configuration_hash
    equal!(config[:host].to_s, options[:host], "Database hostname")
    equal!(connection.current_database, options[:db], "Database name")
    # Do not print a URL, password, or hostname.
    puts "Render service: verified"
    puts "Database: verified"
    connection
  end

  def self.documents!
    directory = Rails.root.join("db", "materials", "preexam")
    paths = Dir.glob(directory.join("{PB,PP}*.json").to_s)
    equal!(paths.map { |p| File.basename(p, ".json") }.sort, EXPECTED.map(&:last).sort, "JSON files")
    documents = EXPECTED.map do |series, code|
      data = JSON.parse(File.read(directory.join("#{code}.json"), encoding: "bom|utf-8"))
      equal!(data.fetch("material_series"), series, "#{code} series")
      equal!(data.fetch("material_code"), code, "#{code} code")
      validator = Materials::RegistrationValidator.new(data)
      check!(validator.valid?, "#{code} invalid registration document: #{validator.errors.inspect}")
      data
    end
    equal!(documents.size, 35, "Material count")
    equal!(documents.sum { |d| d.fetch("response_spec").fetch("blanks").size }, TOTAL_BLANKS, "Blank count")
    equal!(documents.sum { |d| d.fetch("choices").size }, TOTAL_CHOICES, "Choice count")
    documents
  end

  def self.preflight!(connection, options)
    versions = connection.select_values("SELECT version FROM schema_migrations")
    check!((REQUIRED_MIGRATIONS - versions).empty?, "Required schema migrations missing.")
    check!(connection.migration_context.needs_migration? == false, "Pending migrations found.")
    check!(Genre.exists?(options[:genre_id]), "Unknown genre.")
    check!(Level.exists?(options[:level_id]), "Unknown level.")
    %w[questions choices answers].each do |table|
      sequence = connection.select_value("SELECT pg_get_serial_sequence(#{connection.quote(table)}, 'id')")
      check!(sequence && !sequence.empty?, "#{table}: missing ID sequence")
      max_id = connection.select_value("SELECT COALESCE(MAX(id), 0) FROM #{connection.quote_table_name(table)}").to_i
      row = connection.select_one("SELECT last_value, is_called FROM #{connection.quote_table_name(sequence)}")
      increment = connection.select_value("SELECT seqincrement FROM pg_sequence WHERE seqrelid = #{connection.quote(sequence)}::regclass").to_i
      check!(increment == 1, "#{table}: unexpected sequence increment")
      called = [true, "t", "true"].include?(row.fetch("is_called"))
      next_id = row.fetch("last_value").to_i + (called ? increment : 0)
      check!(next_id > max_id, "#{table}: ID sequence does not exceed MAX(id); stop without resetting.")
    end
  end

  def self.no_existing_materials!
    check!(Question.where(material_series: [BASIC, PRACTICE]).count.zero?,
           "Production already has preexam materials; stop without changing or deleting them.")
  end

  def self.grade_check!(grader, responses, correct)
    result = grader.grade(responses)
    total = correct.size
    count = correct.count { |id, value| responses[id] == value }
    equal!(result[:fully_correct], total == count, "Fully correct")
    equal!(result[:total_count], total, "Total count")
    equal!(result[:correct_count], count, "Correct count")
    equal!(result[:incorrect_count], total - count, "Incorrect count")
    equal!(result[:correct_rate], (count.to_f / total * 100).round(1), "Correct rate")
    equal!(result[:blank_results].map { |row| row[:blank_id] }.sort, correct.keys.sort, "Graded blank IDs")
    result[:blank_results].each do |row|
      id = row.fetch(:blank_id)
      equal!(row[:correct], responses.fetch(id) == correct.fetch(id), "Blank judgment")
      equal!(row[:selected_option_key], responses.fetch(id), "Selected option")
      equal!(row[:correct_option_key], correct.fetch(id), "Correct option")
    end
  end

  def self.verify!(documents, options)
    records = Question.where(material_series: [BASIC, PRACTICE]).to_a
    equal!(records.map { |q| [q.material_series, q.material_code] }.sort, EXPECTED.sort, "Database materials")
    documents.each do |data|
      code = data.fetch("material_code")
      begin
        question = records.find { |q| q.material_code == code }
        equal!(question.published_at, nil, "Published state")
        equal!(question.genre_id, options[:genre_id], "Genre")
        equal!(question.level_id, options[:level_id], "Level")
        %w[material_series material_code material_title material_difficulty response_spec].each do |key|
          equal!(question.public_send(key), data.fetch(key), key)
        end
        qdata = data.fetch("question")
        equal!(question.text, qdata["text"] || data.fetch("material_title"), "Question text")
        equal!(question.hint, qdata["hint"], "Hint")
        equal!(question.content_blocks, qdata.fetch("content_blocks"), "Question blocks")
        choices = question.choices.to_a
        sort = ->(row) { [row[0], row[1].to_i] }
        equal!(choices.map { |c| CHOICE_KEYS.map { |k| c.public_send(k) } }.sort_by(&sort),
               data.fetch("choices").map { |c| CHOICE_KEYS.map { |k| c[k] } }.sort_by(&sort), "Choices")
               check!(choices.all? { |choice| choice.is_answer == 0 }, "Legacy is_answer")
        answers = Answer.where(question_id: question.id).to_a
        equal!(answers.size, 1, "Answer count")
        answer = answers.first
        adata = data.fetch("answer")
        equal!(answer.answer, adata["answer"], "Answer text")
        equal!(answer.content_blocks, adata.fetch("content_blocks"), "Answer blocks")
        equal!(answer.correct_responses, adata.fetch("correct_responses"), "Correct responses")

        grader = Preexam::Grader.new(question)
        check!(grader.validate_material!, "Grader validation")
        correct = answer.correct_responses
        blanks = question.response_spec.fetch("blanks")
        wrong = blanks.to_h do |blank|
          id = blank.fetch("id")
          option = choices.find do |c|
            c.answer_group_key == blank.fetch("answer_group_key") && c.option_key != correct.fetch(id)
          end
          check!(option, "No alternative option")
          [id, option.option_key]
        end
        grade_check!(grader, correct.dup, correct)
        grade_check!(grader, wrong.dup, correct)
        blanks.each do |blank|
          id = blank.fetch("id")
          grade_check!(grader, correct.merge(id => wrong.fetch(id)), correct)
        end
        if question.material_series == PRACTICE
          pages = Preexam::QuestionPages.build(question.content_blocks, blanks)
          check!(pages, "Practice pages invalid")
          equal!(pages.fetch(:pages).map { |p| p.fetch(:number) }, [1, 2, 3, 4], "Practice pages")
        end
        puts "#{code} OK (unpublished)"
      rescue StandardError => error
        raise RuntimeError, "#{code}: #{error.message}"
      end
    end
    true
  end

  def self.run!
    options = options!
    connection = guard!(options)
    documents = documents!
    importer = Materials::RegistrationImporter.new(documents, genre_id: options[:genre_id], level_id: options[:level_id])
    mode = options.fetch(:mode)
    puts "Mode: #{mode.to_s.upcase}"

    if mode == :apply
      # The importer uses a savepoint. The surrounding transaction remains
      # responsible for rollback if post-import verification fails.
      result = Question.transaction do
        locked = connection.select_value("SELECT pg_try_advisory_xact_lock(#{LOCK_ID})")
        check!([true, "t", "true"].include?(locked), "Another release import is in progress.")
        preflight!(connection, options)
        no_existing_materials!
        summary = importer.call(dry_run: false)
        verify!(documents, options)
        summary
      end
      check!(result, "Import rolled back.")
      puts JSON.pretty_generate(result)
      puts "IMPORT OK (35 unpublished)"
    else
      Question.transaction do
        connection.execute("SET TRANSACTION READ ONLY")
        preflight!(connection, options)
        if mode == :dry_run
          no_existing_materials!
          puts JSON.pretty_generate(importer.call(dry_run: true))
          puts "DRY RUN OK (no writes)"
        else
          verify!(documents, options)
          puts "VERIFY OK (35 unpublished, 174 blanks, 540 choices)"
        end
      end
    end
  rescue StandardError => error
    warn "RELEASE CHECK FAILED: #{error.class}: #{error.message}"
    exit 1
  end
end

PreexamProductionImport.run!
