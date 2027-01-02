require 'json'
require 'fileutils'
require 'securerandom'
module LegacyPractice02502
  IDS = [324,325,326,335].freeze
  MODELS = {'question'=>Question,'choices'=>Choice,'answer'=>Answer}.freeze
  def self.documents
    IDS.map { |id| JSON.parse(File.read(Rails.root.join('db','materials','legacy_practice',"Q#{id}.json"), encoding: 'UTF-8')) }
  end
  def self.truth(v)
    return true if [true,1,'1','true'].include?(v)
    return false if [false,0,'0','false'].include?(v)
    raise "Unknown is_answer: #{v.inspect}"
  end
  def self.attrs(model, row)
    row.each_with_object({}) do |(k,v), h|
      raise "Unknown column #{model}.#{k}" unless model.column_names.include?(k)
      h[k] = if v == '' || v.nil?
        nil
      elsif k == 'is_answer'
        model.columns_hash[k].type == :boolean ? truth(v) : (truth(v) ? 1 : 0)
      else
        model.type_for_attribute(k).cast(v)
      end
    end
  end
  def self.check_document(d)
    id=d.fetch('question_id'); s=d.fetch('source'); u=d.fetch('updates')
    raise 'Wrong source ID' unless s['question']['id'].to_i==id && s['question']['level_id']=='4' && s['question']['material_series'].to_s.empty?
    raise 'Wrong choices' unless s['choices'].size==4 && s['choices'].all? { |c| c['question_id'].to_i==id } && s['choices'].map { |c| c['id'] }.sort==u['choices'].keys.sort
    correct=s['choices'].select { |c| truth(c['is_answer']) }
    raise 'Wrong answer' unless correct.size==1 && s['answer']['question_id'].to_i==id && s['answer']['answer']==correct.first['choice']
    [[u['question'],%w[text hint image content_blocks]],[u['answer'],%w[content_blocks]],*u['choices'].values.map { |v| [v,%w[choice image commentary content_blocks commentary_blocks]] }].each do |v,allowed|
      raise 'Unexpected update field' unless (v.keys-allowed).empty?
      v.each do |k,b|
        next unless k.end_with?('blocks')
        validator=Materials::Validator.new(b)
        raise "Invalid material #{id}: #{validator.errors.inspect}" unless validator.valid?
      end
    end
    document=Materials::ExplanationDocument.new(u['answer']['content_blocks'])
    raise "Invalid explanation #{id}" unless document.valid? && !document.structured?
  end
  def self.records(d, lock: false)
    id=d['question_id']; s=d['source']; u=d['updates']
    q=Question.where(id:id); c=Choice.where(question_id:id); a=Answer.where(question_id:id)
    q,c,a=[q,c,a].map(&:lock) if lock
    q=q.to_a; c=c.to_a; a=a.to_a
    raise "Missing or extra records #{id}" unless q.size==1 && a.size==1 && c.map(&:id).sort==s['choices'].map { |r| r['id'].to_i }.sort
    [[q.first,s['question'],u['question']], [a.first,s['answer'],u['answer']]] + c.map { |r| [r,s['choices'].find { |x| x['id'].to_i==r.id },u['choices'].fetch(r.id.to_s)] }
  end
  def self.verify(record, source)
    attrs(record.class,source).each do |k,v|
      next if %w[created_at updated_at].include?(k)
      actual=record[k]
      same = if k=='is_answer'
        truth(actual)==truth(v)
      elsif v.nil? && actual==''
        true
      else
        actual==v
      end
      raise "Source mismatch #{record.class} #{record.id} #{k}" unless same
    end
  end
  def self.run
    apply=ENV['LEGACY_APPLY']=='YES'
    raise 'Explicit confirmation required' if apply && ENV['LEGACY_CONFIRM']!='UPDATE_324_325_326_335'
    ds=documents; raise 'Unexpected IDs' unless ds.map { |d| d['question_id'] }==IDS
    ds.each { |d| check_document(d) }
    ActiveRecord::Base.transaction do
      pairs=ds.flat_map { |d| records(d,lock:apply) }
      pairs.each { |r,s,_| verify(r,s) }
      puts "Verified #{pairs.size} records; #{Rails.env}; apply=#{apply}"
      if apply
        dir=ENV['LEGACY_BACKUP_DIR']; raise 'Set LEGACY_BACKUP_DIR to an existing writable directory outside the repository' unless dir && File.directory?(dir)
        path=File.join(dir,"legacy_02502_#{Time.now.utc.strftime('%Y%m%dT%H%M%S')}_#{SecureRandom.hex(4)}.json")
        File.open(path,File::WRONLY|File::CREAT|File::EXCL,0600) do |f|
          f.write(JSON.pretty_generate(pairs.map { |r,_,_| {'model'=>r.class.name,'attributes'=>r.attributes} })); f.flush; f.fsync
        end
        puts "Backup: #{path}"
        pairs.each { |r,_,u| r.update!(u) }
        pairs.each { |r,_,u| r.reload; u.each { |k,v| raise "Verification failed #{r.id} #{k}" unless r[k]==v } }
      end
    end
    puts apply ? 'Committed.' : 'Dry run complete; no writes.'
  end
end
LegacyPractice02502.run if ENV['LEGACY_SETUP']!='YES'
