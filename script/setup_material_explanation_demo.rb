# 開発環境専用：新方式の解説表示確認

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

question = Question.find_by!(
  text: "【開発確認用・新方式】配列の合計"
)

answer = Answer.find_by!(question_id: question.id)

correct_choice = nil

ActiveRecord::Base.transaction do

  # 正解・解説の教材データ

  answer.update!(
    content_blocks: {
      "version" => 1,
      "blocks" => [
        {
          "type" => "text",
          "format" => "markdown",
          "content" => "**正解：Sum = Sum + Data[i]**"
        },
        {
          "type" => "text",
          "content" =>
            "それまでの合計に配列の要素を加えていく。"
        },
        {
          "type" => "heading",
          "level" => 2,
          "content" => "完成したプログラム"
        },
        {
          "type" => "code",
          "language" => "pseudocode",
          "lines" => [
            "Data = [10, 20, 30, 40]",
            "Sum = 0",
            "i を 0 から 3 まで 1 ずつ増やしながら繰り返す:",
            "    Sum = Sum + Data[i]",
            "表示する(Sum)"
          ]
        },
        {
          "type" => "heading",
          "level" => 2,
          "content" => "トレース表"
        },
        {
          "type" => "table",
          "style" => "trace",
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
        },
        {
          "type" => "text",
          "format" => "markdown",
          "content" =>
            "最終的にSumには**100**が代入される。"
        }
      ]
    }
  )

  # 正しい選択肢の解説

  correct_choice = question.choices.to_a.find do |choice|
    [true, 1, "1"].include?(choice.is_answer)
  end

  raise "Correct choice not found" unless correct_choice

  correct_choice.update!(
    commentary_blocks: {
      "version" => 1,
      "blocks" => [
        {
          "type" => "text",
          "format" => "markdown",
          "content" =>
            "**それまでの合計を残すこと**が重要である。"
        },
        {
          "type" => "code",
          "language" => "pseudocode",
          "line_numbers" => false,
          "lines" => [
            "Sum = Sum + Data[i]"
          ]
        },
        {
          "type" => "table",
          "style" => "standard",
          "headers" => [
            "処理前のSum",
            "加える値",
            "処理後のSum"
          ],
          "rows" => [
            [30, 30, 60]
          ]
        }
      ]
    }
  )

  # 保存前後の教材仕様を確認

  [answer.content_blocks,
   correct_choice.commentary_blocks].each do |data|

    validator = Materials::Validator.new(data)

    unless validator.valid?
      raise validator.errors.inspect
    end

  end

end

puts "QUESTION ID: #{question.id}"
puts "ANSWER ID: #{answer.id}"
puts "CORRECT CHOICE ID: #{correct_choice.id}"
puts "DEMO EXPLANATION OK"