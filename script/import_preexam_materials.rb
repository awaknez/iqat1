require "json"
require "optparse"

# P-3-07ではローカル開発DBのみを対象にする。
# 本番登録・公開は別工程。デフォルトは書き込みなし。
begin
  args = ARGV.dup
  args.shift if args.first == "--"
  options = { dry_run: true }
  parser = OptionParser.new do |opts|
    opts.banner = "Usage: rails runner -e development script/import_preexam_materials.rb -- --genre-id ID --level-id ID [--apply] FILE_OR_DIRECTORY..."
    opts.on("--genre-id ID", Integer) { |id| options[:genre_id] = id }
    opts.on("--level-id ID", Integer) { |id| options[:level_id] = id }
    opts.on("--apply", "Actually register unpublished materials") { options[:dry_run] = false }
    opts.on("--dry-run", "Validate without writes (default)") { options[:dry_run] = true }
    opts.on("-h", "--help") { puts opts; exit 0 }
  end
  parser.parse!(args)
  unless Rails.env.development?
    abort "This script is restricted to the local development environment."
  end
  connection = ActiveRecord::Base.connection
  config = ActiveRecord::Base.connection_db_config.configuration_hash
  host = config[:host]
  unless connection.adapter_name == "PostgreSQL" &&
         connection.current_database == "iqat1_development" &&
         ([nil, "", "localhost", "127.0.0.1", "::1"].include?(host))
    abort "Unexpected database. No registration performed."
  end
  unless args.any? && options[:genre_id] && options[:level_id]
    abort parser.to_s
  end

  paths = args.flat_map do |path|
    if File.directory?(path)
      files = Dir.glob(File.join(path, "*.json")).sort
      raise ArgumentError, "No JSON files found in directory: #{path}" if files.empty?
      files
    elsif File.file?(path) && File.extname(path).downcase == ".json"
      [path]
    else
      raise ArgumentError, "JSON file or directory not found: #{path}"
    end
  end
  raise ArgumentError, "No JSON files found" if paths.empty?
  docs = paths.map do |path|
    begin
      JSON.parse(File.read(path, encoding: "bom|utf-8"))
    rescue JSON::ParserError => error
      raise ArgumentError, "#{path}: #{error.message}"
    end
  end

  if !options[:dry_run] && docs.any? { |doc| doc.is_a?(Hash) && doc["material_title"] == "登録形式確認用サンプル（実教材ではありません）" }
    abort "The example material may only be used for dry run."
  end

  puts "Database: #{connection.current_database}"
  puts "Mode: #{options[:dry_run] ? 'DRY RUN' : 'APPLY (unpublished)'}"
  puts "Files:"
  paths.each_with_index { |path, i| puts "  #{i + 1}: #{path}" }

  result = Materials::RegistrationImporter.new(
    docs, genre_id: options[:genre_id], level_id: options[:level_id]
  ).call(dry_run: options[:dry_run])

  puts JSON.pretty_generate(result)
  puts(options[:dry_run] ? "DRY RUN OK (no writes)" : "IMPORT OK (unpublished)")
rescue StandardError => error
  warn "IMPORT FAILED: #{error.class}: #{error.message}"
  exit 1
end
