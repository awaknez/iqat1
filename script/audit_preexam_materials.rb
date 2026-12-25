# frozen_string_literal: true
# P-5-05: read-only audit of the 35 preexam registration documents.
# Run in local development: bundle exec rails runner -e development script/audit_preexam_materials.rb
require "json"

module PreexamReleaseAudit
  BASIC = "preexam_2027_basic"
  PRACTICE = "preexam_2027_practice"
  EXPECTED = (1..30).map { |i| [BASIC, format("PB%02d", i)] } +
             (1..5).map { |i| [PRACTICE, format("PP%02d", i)] }
  CHOICE_KEYS = %w[answer_group_key option_key choice content_blocks commentary commentary_blocks]

  def self.check!(condition, label)
    raise RuntimeError, label unless condition
  end

  def self.equal!(actual, expected, label)
    check!(actual == expected, "#{label}: mismatch")
  end

  def self.grade!(grader, responses, correct, context)
    result = grader.grade(responses)
    total = correct.length
    count = correct.count { |id, option| responses[id] == option }
    equal!(result[:fully_correct], count == total, "#{context} fully_correct")
    equal!(result[:total_count], total, "#{context} total_count")
    equal!(result[:correct_count], count, "#{context} correct_count")
    equal!(result[:incorrect_count], total - count, "#{context} incorrect_count")
    equal!(result[:correct_rate], (count.to_f / total * 100).round(1), "#{context} correct_rate")
    equal!(result[:blank_results].map { |r| r[:blank_id] }.sort, correct.keys.sort, "#{context} blank IDs")
    result[:blank_results].each do |row|
      id = row.fetch(:blank_id)
      equal!(row[:selected_option_key], responses[id], "#{context}/#{id} selected")
      equal!(row[:correct_option_key], correct[id], "#{context}/#{id} correct option")
      equal!(row[:correct], responses[id] == correct[id], "#{context}/#{id} judgment")
    end
  end

  def self.reject!(grader, responses, label)
    begin
      grader.grade(responses)
    rescue Preexam::Grader::InvalidResponse
      return
    end
    raise RuntimeError, "#{label}: invalid response accepted"
  end

  def self.audit!(question, data, series, code)
    validator = Materials::RegistrationValidator.new(data)
    check!(validator.valid?, "RegistrationValidator: #{validator.errors.inspect}")
    equal!(data.fetch("material_code"), code, "JSON code")
    equal!(data.fetch("material_series"), series, "JSON series")
    equal!(question.published_at, nil, "published_at")
    %w[material_code material_series material_title material_difficulty response_spec].each do |key|
      equal!(question.public_send(key), data.fetch(key), key)
    end
    qdata = data.fetch("question")
    equal!(question.text, qdata["text"] || data.fetch("material_title"), "question.text")
    equal!(question.hint, qdata["hint"], "question.hint")
    equal!(question.content_blocks, qdata.fetch("content_blocks"), "question.content_blocks")
    check!(Genre.exists?(question.genre_id), "genre record missing")
    check!(Level.exists?(question.level_id), "level record missing")

    db_choices = question.choices.to_a
    actual_choices = db_choices.map { |c| CHOICE_KEYS.map { |k| c.public_send(k) } }
    expected_choices = data.fetch("choices").map { |c| CHOICE_KEYS.map { |k| c[k] } }
    sorter = ->(row) { [row[0], row[1].to_i] }
    equal!(actual_choices.sort_by(&sorter), expected_choices.sort_by(&sorter), "choices")
    check!(db_choices.all? { |c| c.is_answer == false }, "choice legacy is_answer")

    answers = Answer.where(question_id: question.id).to_a
    equal!(answers.size, 1, "answer count")
    answer = answers.first
    adata = data.fetch("answer")
    equal!(answer.answer, adata["answer"], "answer.answer")
    equal!(answer.content_blocks, adata.fetch("content_blocks"), "answer.content_blocks")
    equal!(answer.correct_responses, adata.fetch("correct_responses"), "answer.correct_responses")
    explanation = Materials::ExplanationDocument.new(answer.content_blocks)
    check!(explanation.valid?, "ExplanationDocument: #{explanation.errors.inspect}")

    grader = Preexam::Grader.new(question)
    check!(grader.validate_material!, "Grader material validation")
    correct = answer.correct_responses
    blanks = question.response_spec.fetch("blanks")
    wrong = blanks.to_h do |blank|
      id = blank.fetch("id")
      group = blank.fetch("answer_group_key")
      option = db_choices.find { |c| c.answer_group_key == group && c.option_key != correct.fetch(id) }
      check!(option, "no wrong option for #{id}")
      [id, option.option_key]
    end
    grade!(grader, correct.dup, correct, "all correct")
    grade!(grader, wrong.dup, correct, "all wrong")
    blanks.each do |blank|
      id = blank.fetch("id")
      grade!(grader, correct.merge(id => wrong.fetch(id)), correct, "one wrong #{id}")
    end
    first = blanks.first.fetch("id")
    reject!(grader, correct.reject { |id, _| id == first }, "missing response")
    reject!(grader, correct.merge(first => "__invalid__"), "invalid option")

    page_count = nil
    if series == PRACTICE
      pages = Preexam::QuestionPages.build(question.content_blocks, blanks)
      check!(pages, "QuestionPages could not split the document")
      equal!(pages.fetch(:pages).map { |page| page.fetch(:number) }, [1, 2, 3, 4], "practice page numbers")
      page_ids = pages.fetch(:pages).flat_map { |page| page.fetch(:blanks).map { |b| b.fetch("id") } }
      equal!(page_ids.sort, correct.keys.sort, "practice page blank IDs")
      page_count = pages.fetch(:pages).size
    end
    puts "#{code} OK blanks=#{blanks.size} choices=#{db_choices.size}#{page_count ? " pages=#{page_count}" : ""}"
    [blanks.size, db_choices.size, page_count || 0, blanks.size + 4]
  end

  def self.run!
    abort "Local development only." unless Rails.env.development?
    connection = ActiveRecord::Base.connection
    host = ActiveRecord::Base.connection_db_config.configuration_hash[:host]
    abort "Unexpected database." unless connection.adapter_name == "PostgreSQL" &&
      connection.current_database == "iqat1_development" &&
      [nil, "", "localhost", "127.0.0.1", "::1"].include?(host)

    puts "Database: #{connection.current_database}"
    puts "Mode: READ ONLY"
    errors = []
    passed = 0
    totals = [0, 0, 0, 0]

    Question.transaction do
      connection.execute("SET TRANSACTION READ ONLY")
      rows = Question.where(material_series: [BASIC, PRACTICE]).to_a
      actual = rows.map { |q| [q.material_series, q.material_code] }
      errors << "DB material codes missing, extra or duplicated" unless actual.sort_by { |key| key.join("/") } == EXPECTED.sort_by { |key| key.join("/") }
      directory = Rails.root.join("db", "materials", "preexam")
      files = Dir.glob(directory.join("{PB,PP}*.json").to_s).map { |p| File.basename(p, ".json") }.sort
      errors << "JSON filenames missing or extra" unless files == EXPECTED.map(&:last).sort
      errors << "Published preexam materials found" if Question.published_preexam_materials.exists?
      EXPECTED.each do |series, code|
        begin
          matching = rows.select { |q| q.material_series == series && q.material_code == code }
          equal!(matching.size, 1, "DB material count")
          data = JSON.parse(File.read(directory.join("#{code}.json"), encoding: "bom|utf-8"))
          values = audit!(matching.first, data, series, code)
          totals = totals.zip(values).map { |a, b| a + b }
          passed += 1
        rescue StandardError => error
          errors << "#{code}: #{error.class}: #{error.message}"
          puts "#{code} FAILED: #{error.message}"
        end
      end
    end

    puts "PASS: #{passed}/#{EXPECTED.size}"
    puts "Practice pages: #{totals[2]}"
    puts "Blank count: #{totals[0]}"
    puts "Choice count: #{totals[1]}"
    puts "Grading checks: #{totals[3]}"
    if errors.empty?
      puts "AUDIT OK (read only)"
    else
      warn "AUDIT FAILED"
      errors.each { |error| warn error }
      exit 1
    end
  end
end

PreexamReleaseAudit.run!
