# frozen_string_literal: true
require 'pathname'
# Load shared validation and record lookup without running the initial importer.
previous_setup = ENV['LEGACY_SETUP']
begin
  ENV['LEGACY_SETUP'] = 'YES'
  require_relative 'update_legacy_practice_materials'
ensure
  ENV['LEGACY_SETUP'] = previous_setup
end
module LegacyPracticeBlanks02502
  BASE = LegacyPractice02502
  COUNTS = {324=>5,325=>1,326=>5,335=>15}.freeze
  def self.previous_blocks(blocks, id)
    old = JSON.parse(JSON.generate(blocks))
    count = 0
    old.fetch('blocks').each do |block|
      next unless block['type']=='text' && block.key?('blanks')
      definitions = block.delete('blanks').to_h { |b| [b.fetch('id'), b.fetch('label')] }
      block['content'] = block.fetch('content').gsub(/\{\{blank:([A-Z])\}\}/) do
        count += 1
        "（#{definitions.fetch(Regexp.last_match(1))}）"
      end
    end
    raise "Unexpected blank count #{id}: #{count}" unless count == COUNTS.fetch(id)
    old
  end
  def self.run
    raise 'Development only' unless Rails.env.development?
    apply = ENV['LEGACY_APPLY']=='YES'
    raise 'Explicit confirmation required' if apply && ENV['LEGACY_CONFIRM']!='BLANKS_324_325_326_335'
    ds = BASE.documents
    raise 'Unexpected IDs' unless ds.map { |d| d['question_id'] } == BASE::IDS
    ds.each { |d| BASE.check_document(d) }
    ActiveRecord::Base.transaction do
      pairs = ds.flat_map { |d| BASE.records(d, lock: apply) }
      targets = []
      pairs.each do |r,s,u|
        expected = s.merge(u)
        if r.is_a?(Question)
          new_blocks = u.fetch('content_blocks')
          old_blocks = previous_blocks(new_blocks,r.id)
          validator = Materials::Validator.new(old_blocks)
          raise "Invalid previous material #{r.id}" unless validator.valid?
          expected['content_blocks'] = old_blocks
          targets << [r,new_blocks]
        end
        BASE.verify(r,expected)
      end
      raise 'Unexpected target count' unless targets.size==4 && pairs.size==24
      puts "Verified #{pairs.size} updated records; #{Rails.env}; apply=#{apply}"
      if apply
        dir = ENV['LEGACY_BACKUP_DIR']
        raise 'Set LEGACY_BACKUP_DIR to an existing writable directory outside the repository' unless dir && File.directory?(dir) && File.writable?(dir)
        dir = File.realpath(dir)
        repo = File.realpath(Rails.root.to_s)
        a,b = [dir,repo].map { |p| p.tr('\\','/').sub(%r{/+$},'') }
        a,b = a.downcase,b.downcase if Gem.win_platform?
        raise 'Backup directory must be outside repository' if a==b || a.start_with?(b+'/')
        path = File.join(dir,"legacy_02502_blanks_#{Time.now.utc.strftime('%Y%m%dT%H%M%S')}_#{SecureRandom.hex(4)}.json")
        File.open(path,File::WRONLY|File::CREAT|File::EXCL,0600) do |f|
          f.write(JSON.pretty_generate(pairs.map { |r,_,_| {'model'=>r.class.name,'attributes'=>r.attributes} })); f.flush; f.fsync
        end
        puts "Backup: #{path}"
        targets.each { |r,blocks| r.update!(content_blocks: blocks) }
        pairs.each { |r,s,u| r.reload; BASE.verify(r,s.merge(u)) }
      end
    end
    puts apply ? 'Committed.' : 'Dry run complete; no writes.'
  end
end
LegacyPracticeBlanks02502.run
