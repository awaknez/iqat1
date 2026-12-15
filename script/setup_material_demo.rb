# ローカル開発専用の教材登録スクリプト

unless Rails.env.development?
  abort "Development environment only."
end

connection = ActiveRecord::Base.connection

unless connection.adapter_name == "PostgreSQL" &&
       connection.select_value("SELECT current_database()") == "iqat1_development" &&
       connection.select_value("SELECT inet_server_addr()::text") == "127.0.0.1/32"
  abort "Unexpected database connection."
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

def code_block(lines)
  {
    "type" => "code",
    "language" => "pseudocode",
    "lines" => lines
  }
end

ActiveRecord::Base.transaction do

  genre = Genre.find_or_create_by!(
    name: "開発確認用"
  )

  level = Level.find_or_create_by!(id: 1) do |record|
    record.name = "基礎"
  end

  # ========================================
  # 1. 従来方式の教材
  # ========================================

  legacy_question = Question.find_or_initialize_by(
    text: "【開発確認用・従来方式】変数とは何か。"
  )

  legacy_question.assign_attributes(
    genre_id: genre.id,
    level_id: level.id,
    content_blocks: nil
  )

  legacy_question.save!

  # ========================================
  # 2. 新方式の教材
  # ========================================

  new_question = Question.find_or_initialize_by(
    text: "【開発確認用・新方式】配列の合計"
  )

  new_question.assign_attributes(
    genre_id: genre.id,
    level_id: level.id,

    content_blocks: material(

      {
        "type" => "heading",
        "level" => 2,
        "content" => "配列の要素の合計を求める"
      },

      text_block(
        "次のプログラムは、配列Dataのすべての要素の合計を求めるものである。"
      ),

      {
        "type" => "table",
        "style" => "array",
        "caption" => "配列 Data",
        "rows" => [[10, 20, 30, 40]]
      },

      {
        "type" => "code",
        "language" => "pseudocode",
        "lines" => [
          "Data = [10, 20, 30, 40]",
          "Sum = 0",
          "i を 0 から 3 まで 1 ずつ増やしながら繰り返す:",
          "    {{blank:A}}",
          "表示する(Sum)"
        ],
        "blanks" => [
          {
            "id" => "A",
            "label" => "ア",
            "size" => "large"
          }
        ]
      },

      text_block(
        "空欄アに入る最も適切な処理を選びなさい。"
      )

    )
  )

  new_question.save!

  # ========================================
  # 3. 選択肢と正解の登録
  # ========================================

  datasets = [

    {
      question: legacy_question,
      choices: [
        "値を保存するための名前付きの領域",
        "プログラムの実行結果",
        "条件分岐の命令",
        "繰り返しの回数"
      ],
      correct_index: 0,
      rich: false
    },

    {
      question: new_question,
      choices: [
        "Sum = Sum + Data[i]",
        "Sum = Data[i]",
        "Sum = Sum + i",
        "Data[i] = Sum"
      ],
      correct_index: 0,
      rich: true
    }

  ]

  datasets.each do |dataset|

    question = dataset[:question]

    # このスクリプトで登録した確認用問題だけを更新
    question.choices.delete_all

    dataset[:choices].each_with_index do |value, index|

      correct = index == dataset[:correct_index]

      Choice.create!(
        question_id: question.id,
        choice: value,
        is_answer: correct,

        content_blocks: dataset[:rich] ?
          material(code_block([value])) : nil,

        commentary: correct ?
          "正しい処理です。" : "誤った処理です。",

        commentary_blocks: nil
      )

    end

    correct_value =
      dataset[:choices][dataset[:correct_index]]

    # 現行システムのAnswer.find(question.id)に合わせる
    answer = Answer.find_or_initialize_by(id: question.id)

    if answer.persisted? &&
       answer.question_id != question.id
      raise "Answer ID conflict."
    end

    answer.assign_attributes(
      question_id: question.id,
      answer: correct_value,
      content_blocks: nil
    )

    answer.save!

  end

  puts "LEGACY QUESTION ID: #{legacy_question.id}"
  puts "NEW QUESTION ID: #{new_question.id}"
  puts "DEMO MATERIALS: OK"

end

# 開発環境専用
# 4原則に基づく解説の確認用教材

abort "Development only" unless Rails.env.development?

connection = ActiveRecord::Base.connection

abort "PostgreSQL only" unless
  connection.adapter_name == "PostgreSQL"

abort "Unexpected database" unless
  connection.select_value("SELECT current_database()") ==
    "iqat1_development"

abort "Local database only" unless
  connection.select_value("SELECT inet_server_addr()::text") ==
    "127.0.0.1/32"


# ========================================
# 教材データ作成用の共通処理
# ========================================

def material(*blocks)

  {
    "version" => 1,
    "blocks" => blocks
  }

end

def text_block(content, format: "plain")

  {
    "type" => "text",
    "format" => format,
    "content" => content
  }

end

def code_block(lines)

  {
    "type" => "code",
    "language" => "pseudocode",
    "lines" => lines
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

  return if data.nil?

  validator = Materials::Validator.new(data)

  unless validator.valid?
    raise validator.errors.inspect
  end

end


# ========================================
# コピー元の教材
# ========================================

source_question = Question.find_by!(
  text: "【開発確認用・新方式】配列の合計"
)

source_choices = source_question.choices.order(:id).to_a

unless source_choices.length == 4
  abort "Unexpected choice count."
end

section_titles =
  Materials::ExplanationDocument::SECTION_TITLES

principle_titles =
  Materials::ExplanationDocument::PRINCIPLE_TITLES


# ========================================
# 完成したプログラム
# ========================================

completed_code = code_block([

  "Data = [10, 20, 30, 40]",

  "Sum = 0",

  "i を 0 から 3 まで 1 ずつ増やしながら繰り返す:",

  "    Sum = Sum + Data[i]",

  "表示する(Sum)"

])


# ========================================
# トレース表
# ========================================

trace_table = {

  "type" => "table",

  "style" => "trace",

  "caption" => "変数Sumの変化",

  "headers" => [
    "i",
    "Data[i]",
    "処理前のSum",
    "処理後のSum"
  ],

  "rows" => [
    [0, 10, 0, 10],
    [1, 20, 10, 30],
    [2, 30, 30, 60],
    [3, 40, 60, 100]
  ],

  "highlights" => [
    {
      "row" => 3,
      "column" => 3,
      "variant" => "correct"
    }
  ]

}


# ========================================
# SECTION1
# ========================================

section1 = section_block(

  section_titles.fetch("section1"),

  [

    text_block(
      "**正解：Sum = Sum + Data[i]**",
      format: "markdown"
    ),

    text_block(
      "それまでの合計値に、現在の配列の要素を加える。"
    ),

    {
      "type" => "heading",
      "level" => 2,
      "content" => "完成したプログラム"
    },

    completed_code

  ]

)


# ========================================
# 原則①
# ========================================

principle1 = section_block(

  principle_titles.fetch("principle1"),

  [

    text_block(
      "この問題では、配列Dataに保存されたすべての値の合計を求める。"
    ),

    {
      "type" => "table",
      "style" => "array",
      "caption" => "配列Data",
      "rows" => [
        [10, 20, 30, 40]
      ]
    },

    text_block(
      "**10 + 20 + 30 + 40 = 100**",
      format: "markdown"
    )

  ]

)


# ========================================
# 原則②
# ========================================

principle2 = section_block(

  principle_titles.fetch("principle2"),

  [

    text_block(
      Materials::ExplanationDocument::PRINCIPLE2_SUBTITLE
    ),

    text_block(
      "合計を求めるためには、それまでの合計を残しながら、次の値を加えていく必要がある。"
    ),

    completed_code,

    text_block(
      "4行目の処理では、変数Sumに保存されている値とData[i]を加え、その結果を再びSumに代入する。"
    )

  ]

)


# ========================================
# 原則③
# ========================================

principle3 = section_block(

  principle_titles.fetch("principle3"),

  [

    text_block(
      "繰り返し処理によって変数Sumがどのように変化するか、トレース表で確認する。"
    ),

    trace_table,

    text_block(
      "繰り返し処理が終了すると、Sumには**100**が代入されている。",
      format: "markdown"
    )

  ]

)


# ========================================
# 原則④
# ========================================

principle4 = section_block(

  principle_titles.fetch("principle4"),

  [

    text_block(
      "配列の要素数や保存されている値が変わっても、合計を求める処理の基本は変わらない。"
    ),

    code_block([
      "Sum = 0",
      "i を 0 から N - 1 まで 1 ずつ増やしながら繰り返す:",
      "    Sum = Sum + Data[i]"
    ]),

    text_block(
      "Nは配列Dataの要素数を表す。"
    )

  ]

)


# ========================================
# SECTION2
# ========================================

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


# ========================================
# SECTION4
# ========================================

section4 = section_block(

  section_titles.fetch("section4"),

  [

    text_block(
      "**累積処理の基本パターン**",
      format: "markdown"
    ),

    code_block([
      "Sum = Sum + Data[i]"
    ]),

    text_block(
      "この処理は、売上の合計、得点の集計、移動距離の合計など、さまざまな場面に応用できる。"
    )

  ],

  collapsible: true

)


# ========================================
# 4原則方式の解説データ
# ========================================

explanation_data = {

  "version" => 1,

  "explanation_layout" => "four_principles",

  "blocks" => [
    section1,
    section2,
    section4
  ]

}

document =
  Materials::ExplanationDocument.new(explanation_data)

unless document.valid?
  abort document.errors.inspect
end


# ========================================
# 選択肢ごとの解説
# ========================================

commentaries = {

  "Sum = Sum + Data[i]" =>
    "それまでの合計値に現在の配列の要素を加えるため、正しい処理である。",

  "Sum = Data[i]" =>
    "現在の配列の要素でSumを上書きしてしまうため、それまでの合計値が失われる。",

  "Sum = Sum + i" =>
    "配列の要素ではなく、インデックスiを加えている。",

  "Data[i] = Sum" =>
    "Sumを更新せず、配列Dataの要素を書き換えてしまう。"

}


# ========================================
# DB登録
# ========================================

question = nil

ActiveRecord::Base.transaction do

  genre = Genre.find_or_create_by!(
    name: "開発確認用・4原則"
  )

  question = Question.find_or_initialize_by(
    text: "【開発確認用・4原則方式】配列の合計"
  )

  question.assign_attributes(

    genre_id: genre.id,

    level_id: source_question.level_id,

    content_blocks:
      source_question.content_blocks.deep_dup

  )

  validate_material!(question.content_blocks)

  question.save!

  # 今回の確認用問題の選択肢だけを更新する

  question.choices.delete_all

  source_choices.each do |source_choice|

    commentary_data = material(

      text_block(
        commentaries.fetch(source_choice.choice)
      )

    )

    validate_material!(source_choice.content_blocks)

    validate_material!(commentary_data)

    Choice.create!(

      question_id: question.id,

      choice: source_choice.choice,

      is_answer: source_choice.is_answer,

      content_blocks:
        source_choice.content_blocks,

      commentary:
        commentaries.fetch(source_choice.choice),

      commentary_blocks:
        commentary_data

    )

  end

  # 現行システムのAnswer ID仕様に合わせる

  answer = Answer.find_or_initialize_by(
    id: question.id
  )

  if answer.persisted? &&
     answer.question_id != question.id

    raise "Answer ID conflict."

  end

  answer.assign_attributes(

    question_id: question.id,

    answer: "Sum = Sum + Data[i]",

    content_blocks: explanation_data

  )

  answer.save!

end

puts "QUESTION ID: #{question.id}"

puts "STRUCTURED EXPLANATION DEMO: OK"