# ========================================
# SP-08 ステップ実行型教材
# 開発環境専用の総合動作確認データ
# ========================================

abort "Development only" unless Rails.env.development?

connection = ActiveRecord::Base.connection

abort "PostgreSQL only" unless
  connection.adapter_name == "PostgreSQL"

abort "Unexpected database" unless
  connection.select_value("SELECT current_database()") ==
    "iqat1_development"

abort "Local database only" unless
  connection.select_value(
    "SELECT host(inet_server_addr())"
  ) == "127.0.0.1"


# ========================================
# 教材JSONの読み込み
# ========================================

def load_material_block(filename, type)

  path = Rails.root.join(
    "test",
    "fixtures",
    "materials",
    filename
  )

  document = JSON.parse(
    File.read(path, encoding: "UTF-8")
  )

  validator = Materials::Validator.new(document)

  abort validator.errors.inspect unless validator.valid?

  block = document.fetch("blocks").find do |item|
    item["type"] == type
  end

  abort "Material block not found: #{type}" unless block

  block

end


def material(*blocks)

  {
    "version" => 1,
    "blocks" => blocks
  }

end


def text_block(content)

  {
    "type" => "text",
    "content" => content
  }

end


def section_block(title, blocks, collapsible: false)

  {
    "type" => "section",
    "title" => title,
    "collapsible" => collapsible,
    "initially_open" => false,
    "blocks" => blocks
  }

end


def validate_material!(data)

  validator = Materials::Validator.new(data)

  raise validator.errors.inspect unless validator.valid?

end


code_link = load_material_block(
  "PB07_SIM07A.json",
  "code_link"
)

step_trace = load_material_block(
  "PB07_SIM07B.json",
  "step_trace"
)


# ========================================
# 問題文
# ========================================

question_title =
  "【開発確認用・SP08】2つの変数の値の入れ替え"

question_data = material(

  text_block(
    "変数num1には17、num2には32、xには0が代入されている。"
  ),

  text_block(
    "次のプログラムを実行した後のnum1とnum2の値の組合せとして、正しいものを選びなさい。"
  ),

  step_trace.fetch("code").deep_dup

)


# ========================================
# 解説データ
# ========================================

section_titles =
  Materials::ExplanationDocument::SECTION_TITLES

principle_titles =
  Materials::ExplanationDocument::PRINCIPLE_TITLES


section1 = section_block(

  section_titles.fetch("section1"),

  [
    text_block(
      "正解は、num1 = 32、num2 = 17である。"
    ),

    text_block(
      "一時保存用の変数xを利用することで、上書き前の値を保持できる。"
    )
  ]

)


principle1 = section_block(

  principle_titles.fetch("principle1"),

  [
    text_block(
      "このプログラムは、2つの変数の値を入れ替える処理である。"
    )
  ]

)


principle2 = section_block(

  principle_titles.fetch("principle2"),

  [
    code_link
  ]

)


principle3 = section_block(

  principle_titles.fetch("principle3"),

  [
    step_trace
  ]

)


principle4 = section_block(

  principle_titles.fetch("principle4"),

  [
    text_block(
      "変数num1とnum2の値が異なる場合も、一時保存用の変数を利用するという考え方は同じである。"
    )
  ]

)


section2 = section_block(

  section_titles.fetch("section2"),

  [
    principle1,
    principle2,
    principle3,
    principle4
  ],

  collapsible: true

)


section4 = section_block(

  section_titles.fetch("section4"),

  [
    text_block(
      "変数の値を入れ替えるときには、一時保存、上書き、保存した値の代入という順序を意識する。"
    )
  ],

  collapsible: true

)


explanation_data = {

  "version" => 1,

  "explanation_layout" => "four_principles",

  "blocks" => [
    section1,
    section2,
    section4
  ]

}


validate_material!(question_data)
validate_material!(explanation_data)

explanation_document =
  Materials::ExplanationDocument.new(
    explanation_data
  )

abort explanation_document.errors.inspect unless
  explanation_document.valid?


# ========================================
# 選択肢と選択肢別解説
# ========================================

choices = [

  {
    text: "num1 = 32、num2 = 17",
    correct: true,
    commentary:
      "一時保存した17がnum2に代入されるため正しい。"
  },

  {
    text: "num1 = 17、num2 = 32",
    correct: false,
    commentary:
      "これはプログラムを実行する前の値である。"
  },

  {
    text: "num1 = 32、num2 = 32",
    correct: false,
    commentary:
      "最終行ではxに保存されていた17がnum2に代入される。"
  },

  {
    text: "num1 = 17、num2 = 17",
    correct: false,
    commentary:
      "num1にはnum2の元の値である32が代入される。"
  }

]


# ========================================
# 開発用DBへの新規登録
# ========================================

existing = Question.find_by(
  text: question_title
)

if existing

  puts "SP08 DEMO ALREADY EXISTS"
  puts "Question ID: #{existing.id}"

  exit

end


question = ActiveRecord::Base.transaction do

  genre = Genre.find_or_create_by!(
    name: "開発確認用・SP08"
  )

  source_question = Question.find_by!(
    text: "【開発確認用・新方式】配列の合計"
  )

  level = Level.find(
    source_question.level_id
  )

  if Question.where(genre_id: genre.id).exists?
    raise "Unexpected questions in SP08 demo genre"
  end

  new_question = Question.create!(

    genre_id: genre.id,

    level_id: level.id,

    text: question_title,

    content_blocks: question_data

  )

  choices.each do |choice|

    choice_data = material(
      text_block(choice.fetch(:text))
    )

    commentary_data = material(
      text_block(choice.fetch(:commentary))
    )

    validate_material!(choice_data)
    validate_material!(commentary_data)

    Choice.create!(

      question_id: new_question.id,

      choice: choice.fetch(:text),

      is_answer: choice.fetch(:correct),

      commentary: choice.fetch(:commentary),

      content_blocks: choice_data,

      commentary_blocks: commentary_data

    )

  end

  Answer.create!(

    question_id: new_question.id,

    answer: "num1 = 32、num2 = 17",

    content_blocks: explanation_data

  )

  new_question

end


# ========================================
# 登録結果
# ========================================

puts "========================================"
puts "SP08 DEMO SETUP: OK"
puts "Question ID: #{question.id}"
puts "Genre: #{question.genre.name}"
puts "Level: #{question.level.name}"
puts "Choices: #{question.choices.count}"
puts "========================================"