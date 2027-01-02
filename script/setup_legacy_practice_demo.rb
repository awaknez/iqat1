raise 'Development only' unless Rails.env.development?
ENV['LEGACY_SETUP']='YES'
require_relative 'update_legacy_practice_materials'
apply=ENV['LEGACY_APPLY']=='YES'
raise 'Explicit confirmation required' if apply && ENV['LEGACY_CONFIRM']!='SETUP_324_325_326_335'
ds=LegacyPractice02502.documents
raise 'Unexpected IDs' unless ds.map { |d| d['question_id'] }==LegacyPractice02502::IDS
ds.each { |d| LegacyPractice02502.check_document(d) }
ActiveRecord::Base.transaction do
  ds.each do |d|
    s=d['source']; q=s['question']; id=q['id'].to_i
    raise "Question collision #{id}" if Question.exists?(id) || Choice.exists?(question_id:id) || Answer.exists?(question_id:id)
    raise "Missing genre or level for #{id}" unless Genre.exists?(q['genre_id'].to_i) && Level.exists?(q['level_id'].to_i)
    s['choices'].each { |c| raise "Choice collision #{c['id']}" if Choice.exists?(c['id'].to_i) }
    raise "Answer collision #{id}" if Answer.exists?(s['answer']['id'].to_i)
  end
  if apply
    ds.each do |d|
      s=d['source']; Question.create!(LegacyPractice02502.attrs(Question,s['question']))
      s['choices'].each { |c| Choice.create!(LegacyPractice02502.attrs(Choice,c)) }
      Answer.create!(LegacyPractice02502.attrs(Answer,s['answer']))
    end
  end
end
puts apply ? 'Local original records inserted. Explicit IDs used; inspect sequences before adding unrelated records.' : 'Dry run complete; no writes.'
