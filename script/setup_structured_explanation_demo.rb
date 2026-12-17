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

code_link_material = {

  "type" => "code_link",

  "title" => "配列の合計を求める処理",

  "code" => completed_code,

  "items" => [

    {
      "id" => "prepare_data",
      "label" => "配列にデータを用意する",
      "targets" => [
        { "line" => 1 }
      ],
      "explanation" =>
        "配列Dataに、合計を求める対象となる4つの値を保存する。"
    },

    {
      "id" => "initialize_sum",
      "label" => "合計を記録する変数を用意する",
      "targets" => [
        { "line" => 2 }
      ],
      "explanation" =>
        "合計を記録する変数Sumを用意し、初期値として0を代入する。"
    },

    {
      "id" => "loop",
      "label" => "配列の要素を順番に取り出す",
      "targets" => [
        { "line" => 3 },
        {
          "line" => 4,
          "text" => "Data[i]"
        }
      ],
      "explanation" =>
        "変数iを0から3まで変化させ、Data[i]によって配列の要素を順番に取り出す。"
    },

    {
      "id" => "calculate",
      "label" => "それまでの合計に今回の値を加える",
      "targets" => [
        {
          "line" => 4,
          "text" => "Sum + Data[i]"
        }
      ],
      "explanation" =>
        "変数Sumに保存されているそれまでの合計と、今回取り出した配列の要素を加える。"
    },

    {
      "id" => "assign",
      "label" => "計算結果を変数Sumに保存する",
      "targets" => [
        {
          "line" => 4,
          "text" => "Sum",
          "occurrence" => 1
        }
      ],
      "explanation" =>
        "右辺で求めた新しい合計を、左辺の変数Sumに代入する。"
    },

    {
      "id" => "previous_sum",
      "label" => "計算前の合計を参照する",
      "targets" => [
        {
          "line" => 4,
          "text" => "Sum",
          "occurrence" => 2
        }
      ],
      "explanation" =>
        "右辺のSumは、今回の加算を行う前に保存されていた合計を表す。"
    },

    {
      "id" => "display",
      "label" => "最終的な合計を表示する",
      "targets" => [
        { "line" => 5 }
      ],
      "explanation" =>
        "繰り返し処理が終了した後、変数Sumに保存されている合計を表示する。"
    }

  ],

  "initial_item" => "prepare_data"

}


principle2 = section_block(

  principle_titles.fetch("principle2"),

  [

    text_block(
      Materials::ExplanationDocument::PRINCIPLE2_SUBTITLE
    ),

    text_block(
      "合計を求めるためには、それまでの合計を残しながら、次の値を加えていく必要がある。"
    ),

    code_link_material,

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