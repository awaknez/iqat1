require 'test_helper'
require 'nokogiri'

class QuestionsControllerTest < ActionDispatch::IntegrationTest

  setup do

    @genre = Genre.create!(
      name: "統合テスト用ジャンル"
    )

    @other_genre = Genre.create!(
      name: "統合テスト用別ジャンル"
    )

    @level = Level.create!(
      name: "統合テスト用レベル"
    )

    # 従来方式の問題
    @legacy_question = create_test_question(
      genre: @genre,
      modern: false
    )

    # 新方式の問題
    @modern_question = create_test_question(
      genre: @other_genre,
      modern: true
    )

  end

  # ==========================================
  # 01 出題処理
  # ==========================================

  test "01 legacy question can be displayed" do

    start_question(@legacy_question)

    assert_select ".question_text",
                  text: /従来方式のテスト問題/

    assert_select "#button-list .buttons",
                  count: 4

  end

  # ==========================================
  # 02 解答前の解説漏えい防止
  # ==========================================

  test "02 explanation is not included before answering" do

    start_question(@legacy_question)

    assert_empty_commentary_area

    assert_not_includes response.body,
                        "TEST_SECRET_ANSWER"

    assert_not_includes response.body,
                        "TEST_SECRET_COMMENTARY"

    assert_not_includes response.body,
                        "quiz-choice-correct"

  end

  # ==========================================
  # 03 正解
  # ==========================================

  test "03 correct answer returns correct status" do

    start_question(@legacy_question)

    submit_answer(
      @legacy_question,
      correct_choice(@legacy_question).id
    )

    assert_response :success

    assert_equal "correct", response_data["status"]
    assert_equal true, response_data["result"]

  end

  # ==========================================
  # 04 不正解
  # ==========================================

  test "04 incorrect answer returns incorrect status" do

    start_question(@legacy_question)

    submit_answer(
      @legacy_question,
      incorrect_choice(@legacy_question).id
    )

    assert_response :success

    assert_equal "incorrect", response_data["status"]
    assert_equal false, response_data["result"]

  end

  # ==========================================
  # 05 解答を見る
  # ==========================================

  test "05 reveal answer returns revealed status" do

    start_question(@legacy_question)

    submit_answer(@legacy_question, 0)

    assert_response :success

    assert_equal "revealed", response_data["status"]
    assert_nil response_data["result"]

    assert_includes response_data["explanation_html"],
                    "TEST_SECRET_ANSWER"

  end

  # ==========================================
  # 06 正誤判定と解説の一括取得
  # ==========================================

  test "06 response includes explanation html" do

    start_question(@legacy_question)

    submit_answer(
      @legacy_question,
      correct_choice(@legacy_question).id
    )

    assert_response :success

    data = response_data

    assert_equal "correct", data["status"]

    assert_kind_of String, data["explanation_html"]

    assert data["explanation_html"].present?

    document = explanation_document

    assert_equal 1,
                 document.css(".quiz-explanation").length

    assert_equal 4,
                 document.css(".quiz-explanation-choice").length

  end

  # ==========================================
  # 07 選択肢の並び順
  # ==========================================

  test "07 explanation preserves displayed choice order" do

    start_question(@legacy_question)

    document = Nokogiri::HTML(response.body)

    displayed_choices =
      document.css(".material-choice-body").map do |element|
        element.text.strip
      end

    submit_answer(
      @legacy_question,
      correct_choice(@legacy_question).id
    )

    assert_response :success

    explained_choices =
      explanation_document
        .css(".quiz-explanation-choice-content")
        .map do |element|
          element.text.strip
        end

    assert_equal 4, displayed_choices.length

    assert_equal displayed_choices,
                 explained_choices

  end

  # ==========================================
  # 08 同一解答の再送信
  # ==========================================

  test "08 repeated answer does not duplicate score" do

    start_question(@legacy_question)

    choice = correct_choice(@legacy_question)

    2.times do

      submit_answer(@legacy_question, choice.id)

      assert_response :success

      assert_equal "correct",
                   response_data["status"]

    end

    finish_exercise

    assert_score(1, 1)

  end

  # ==========================================
  # 09 解答済みの問題への別解答
  # ==========================================

  test "09 different answer after submission is rejected" do

    start_question(@legacy_question)

    submit_answer(
      @legacy_question,
      correct_choice(@legacy_question).id
    )

    assert_response :success

    submit_answer(
      @legacy_question,
      incorrect_choice(@legacy_question).id
    )

    assert_response :conflict

    assert_equal "この問題はすでに解答済みです。",
                 response_data["message"]

  end

  # ==========================================
  # 10 異なる問題ID
  # ==========================================

  test "10 different question id is rejected" do

    start_question(@legacy_question)

    submit_answer(
      @modern_question,
      correct_choice(@modern_question).id
    )

    assert_response :unprocessable_entity

  end

  # ==========================================
  # 11 存在しない選択肢ID
  # ==========================================

  test "11 nonexistent choice id is rejected" do

    start_question(@legacy_question)

    submit_answer(@legacy_question, -1)

    assert_response :unprocessable_entity

  end

  # ==========================================
  # 12 他の問題の選択肢ID
  # ==========================================

  test "12 choice belonging to another question is rejected" do

    start_question(@legacy_question)

    submit_answer(
      @legacy_question,
      correct_choice(@modern_question).id
    )

    assert_response :unprocessable_entity

  end

  # ==========================================
  # 13 出題前の解答送信
  # ==========================================

  test "13 answer without starting exercise is rejected" do

    submit_answer(
      @legacy_question,
      correct_choice(@legacy_question).id
    )

    assert_response :unprocessable_entity

  end

  # ==========================================
  # 14 従来方式の解説
  # ==========================================

  test "14 legacy explanation can be rendered" do

    start_question(@legacy_question)

    submit_answer(
      @legacy_question,
      correct_choice(@legacy_question).id
    )

    assert_response :success

    document = explanation_document

    assert_includes document.text,
                    "TEST_SECRET_ANSWER"

    assert_includes document.text,
                    "TEST_SECRET_COMMENTARY"

    assert_equal 1,
                 document.css(".quiz-choice-correct").length

    assert_equal 3,
                 document.css(".quiz-choice-incorrect").length

  end

  # ==========================================
  # 15 新方式の問題と解説
  # ==========================================

  test "15 modern question and explanation can be rendered" do

    start_question(@modern_question)

    assert_select ".question_text .material-content",
                  count: 1

    assert_select ".question_text .material-code",
                  count: 1

    assert_select ".question_text .material-table",
                  count: 1

    assert_not_includes response.body,
                        "TEST_MODERN_SECRET"

    submit_answer(
      @modern_question,
      correct_choice(@modern_question).id
    )

    assert_response :success

    document = explanation_document

    assert_includes document.text,
                    "TEST_MODERN_SECRET"

    assert_equal 1,
      document.css(
        ".quiz-explanation-answer .material-content"
      ).length

  end

  # ==========================================
  # 16 コード・表・文字装飾
  # ==========================================

  test "16 modern explanation renders code table and bold text" do

    start_question(@modern_question)

    submit_answer(
      @modern_question,
      correct_choice(@modern_question).id
    )

    assert_response :success

    document = explanation_document

    answer_area =
      document.at_css(".quiz-explanation-answer")

    assert answer_area.present?

    assert_equal 1,
                 answer_area.css(".material-code").length

    assert_equal 1,
                 answer_area.css(".material-table").length

    assert_equal "TEST_MODERN_SECRET",
                 answer_area.at_css("strong").text

    assert_equal 4,
      document.css(
        ".quiz-explanation-choice-commentary .material-content"
      ).length

    assert_equal 4,
      document.css(
        ".quiz-explanation-choice-content .material-code"
      ).length

  end

  # ==========================================
  # 17 成績集計
  # ==========================================

  test "17 score correctly counts correct answer" do

    start_question(@legacy_question)

    submit_answer(
      @legacy_question,
      correct_choice(@legacy_question).id
    )

    assert_response :success

    finish_exercise

    assert_score(1, 1)

  end

  test "17 score correctly counts incorrect answer" do

    start_question(@legacy_question)

    submit_answer(
      @legacy_question,
      incorrect_choice(@legacy_question).id
    )

    assert_response :success

    finish_exercise

    assert_score(1, 0)

  end

  test "17 revealed answer is not counted as correct" do

    start_question(@legacy_question)

    submit_answer(@legacy_question, 0)

    assert_response :success

    finish_exercise

    assert_score(1, 0)

  end

  # ==========================================
  # 18 不正解問題への再挑戦
  # ==========================================

  test "18 incorrect question can be retried" do

    start_question(@legacy_question)

    submit_answer(
      @legacy_question,
      incorrect_choice(@legacy_question).id
    )

    assert_response :success

    finish_exercise

    assert_score(1, 0)

    post retry_questions_path

    assert_response :success

    assert_select(
      "#button-list .buttons[data-question-id='#{@legacy_question.id}']",
      count: 4
    )

    submit_answer(
      @legacy_question,
      correct_choice(@legacy_question).id
    )

    assert_response :success

    assert_equal "correct",
                 response_data["status"]

    finish_exercise

    assert_score(1, 1)

  end

    # ==========================================
  # 19 4原則方式の解説
  # ==========================================

  test "19 structured explanation is not leaked before answering" do

    answer = Answer.find_by!(
      question_id: @modern_question.id
    )

    answer.update!(
      content_blocks: structured_answer_blocks
    )

    start_question(@modern_question)

    assert_empty_commentary_area

    assert_not_includes response.body,
                        "TEST_STRUCTURED_SECRET"

    assert_not_includes response.body,
                        "TEST_SECRET_ANSWER"

    assert_not_includes response.body,
                        "新方式の選択肢解説"

    assert_not_includes response.body,
                        "quiz-choice-correct"

  end


  test "19 structured explanation renders all four sections" do

    answer = Answer.find_by!(
      question_id: @modern_question.id
    )

    answer.update!(
      content_blocks: structured_answer_blocks
    )

    start_question(@modern_question)

    submit_answer(
      @modern_question,
      correct_choice(@modern_question).id
    )

    assert_response :success

    document = explanation_document

    (1..4).each do |number|

      assert_equal 1,
        document.css(
          ".quiz-structured-section#{number}"
        ).length

    end

    assert_includes document.text,
                    "TEST_STRUCTURED_SECRET"

  end


  test "19 structured sections have correct initial state" do

    answer = Answer.find_by!(
      question_id: @modern_question.id
    )

    answer.update!(
      content_blocks: structured_answer_blocks
    )

    start_question(@modern_question)

    submit_answer(@modern_question, 0)

    assert_response :success

    document = explanation_document

    assert_equal 1,

      document.css(
        ".quiz-structured-section1 section.material-section--static"
      ).length

    (2..4).each do |number|

      details = document.at_css(
        ".quiz-structured-section#{number} details"
      )

      assert details

      refute details.key?("open")

    end

  end


  test "19 structured explanation preserves choice order" do

    answer = Answer.find_by!(
      question_id: @modern_question.id
    )

    answer.update!(
      content_blocks: structured_answer_blocks
    )

    start_question(@modern_question)

    displayed_choices = Nokogiri::HTML(response.body)
      .css(".material-choice-body")
      .map { |element| element.text.strip }

    submit_answer(
      @modern_question,
      correct_choice(@modern_question).id
    )

    assert_response :success

    document = explanation_document

    explained_choices = document
      .css(
        ".quiz-structured-section3 .quiz-explanation-choice-content"
      )
      .map { |element| element.text.strip }

    assert_equal displayed_choices,
                 explained_choices

    assert_equal 4,

      document.css(
        ".quiz-structured-section3 .quiz-explanation-choice"
      ).length

  end


  test "19 structured explanation includes next question form" do

    answer = Answer.find_by!(
      question_id: @modern_question.id
    )

    answer.update!(
      content_blocks: structured_answer_blocks
    )

    start_question(@modern_question)

    submit_answer(@modern_question, 0)

    assert_response :success

    document = explanation_document

    form = document.at_css(
      ".quiz-structured-next form"
    )

    assert form

    assert_equal "post",
                 form["method"]

    assert_equal next_question_questions_path,
                 form["action"]

    assert_equal 1,
                 form.css(".nextQuestion").length

  end


  test "19 invalid structured explanation is safely handled" do

    answer = Answer.find_by!(
      question_id: @modern_question.id
    )

    invalid_data = structured_answer_blocks

    invalid_data["blocks"].pop

    answer.update!(
      content_blocks: invalid_data
    )

    start_question(@modern_question)

    submit_answer(@modern_question, 0)

    assert_response :success

    document = explanation_document

    assert_equal 1,
                 document.css(".material-render-error").length

    assert_equal 0,
                 document.css(".quiz-structured-explanation").length

    assert_not_includes document.text,
                        "TEST_STRUCTURED_SECRET"

  end


  test "19 standard and legacy explanations keep original layout" do

    start_question(@legacy_question)

    submit_answer(@legacy_question, 0)

    assert_response :success

    document = explanation_document

    assert_equal 0,
                 document.css(".quiz-structured-explanation").length

    assert_equal 1,
                 document.css(".quiz-explanation-answer").length

    assert_equal 4,
                 document.css(".quiz-explanation-choice").length

    finish_exercise

    reset!

    start_question(@modern_question)

    submit_answer(@modern_question, 0)

    assert_response :success

    document = explanation_document

    assert_equal 0,
                 document.css(".quiz-structured-explanation").length

    assert_equal 1,
                 document.css(".quiz-explanation-answer").length

    assert_equal 4,
                 document.css(".quiz-explanation-choice").length

  end

    # ==========================================
  # 20 文章・コード連動型教材
  # ==========================================

  test "20 PB07 SIM07A material is valid" do

    data = JSON.parse(
      File.read(
        Rails.root.join(
          "test",
          "fixtures",
          "materials",
          "PB07_SIM07A.json"
        ),
        encoding: "UTF-8"
      )
    )

    validator = Materials::Validator.new(data)

    assert validator.valid?,
           validator.errors.inspect

    block = data.fetch("blocks").find do |item|
      item["type"] == "code_link"
    end

    assert block

    assert_equal 6,
                 block.fetch("items").length

    assert_equal 11,
                 block.fetch("code").fetch("lines").length

    assert_equal "save_temp",
                 block.fetch("initial_item")

  end


  test "20 code link is not leaked before answering" do

    answer = Answer.find_by!(
      question_id: @modern_question.id
    )

    answer.update!(
      content_blocks: code_link_answer_blocks
    )

    start_question(@modern_question)

    assert_empty_commentary_area

    assert_select "[data-material-code-link]",
                  count: 0

    assert_not_includes response.body,
                        "上書きされる前の値を一時的に保存する"

  end


  test "20 correct answer returns code link material" do

    answer = Answer.find_by!(
      question_id: @modern_question.id
    )

    answer.update!(
      content_blocks: code_link_answer_blocks
    )

    start_question(@modern_question)

    submit_answer(
      @modern_question,
      correct_choice(@modern_question).id
    )

    assert_response :success

    assert_equal "correct",
                 response_data["status"]

    assert_code_link_response

  end


  test "20 incorrect answer returns code link material" do

    answer = Answer.find_by!(
      question_id: @modern_question.id
    )

    answer.update!(
      content_blocks: code_link_answer_blocks
    )

    start_question(@modern_question)

    submit_answer(
      @modern_question,
      incorrect_choice(@modern_question).id
    )

    assert_response :success

    assert_equal "incorrect",
                 response_data["status"]

    assert_code_link_response

  end


  test "20 revealed answer returns code link material" do

    answer = Answer.find_by!(
      question_id: @modern_question.id
    )

    answer.update!(
      content_blocks: code_link_answer_blocks
    )

    start_question(@modern_question)

    submit_answer(@modern_question, 0)

    assert_response :success

    assert_equal "revealed",
                 response_data["status"]

    assert_code_link_response

  end


  test "20 invalid code link is safely handled" do

    data = code_link_answer_blocks

    data.fetch("blocks").last
        .fetch("items").first["targets"] = [
          { "line" => 999 }
        ]

    answer = Answer.find_by!(
      question_id: @modern_question.id
    )

    answer.update!(
      content_blocks: data
    )

    start_question(@modern_question)

    submit_answer(@modern_question, 0)

    assert_response :success

    document = explanation_document

    assert_equal 0,
                 document.css(
                   "[data-material-code-link]"
                 ).length

    assert_operator document.css(
      ".material-render-error"
    ).length, :>=, 1

  end

    # ==========================================
  # 21 SP-08 ステップ実行型教材
  # ==========================================

  test "21 PB07 SIM07B material is valid" do

    data = step_trace_answer_blocks

    validator = Materials::Validator.new(data)

    assert validator.valid?,
           validator.errors.inspect

    block = data.fetch("blocks").find do |item|
      item["type"] == "step_trace"
    end

    assert block

    assert_equal 3,
                 block.fetch("variables").length

    assert_equal 4,
                 block.fetch("steps").length

    assert_equal 3,
                 block.fetch("code").fetch("lines").length

  end


  test "21 step trace is not leaked before answering" do

    set_step_trace_answer

    start_question(@modern_question)

    assert_empty_commentary_area

    assert_select "[data-material-step-trace]",
                  count: 0

    assert_not_includes response.body,
                        "2つの変数の値を入れ替えよう"

    assert_not_includes response.body,
                        "一時保存用の変数x"

  end


  test "21 correct answer returns step trace material" do

    set_step_trace_answer

    start_question(@modern_question)

    submit_answer(
      @modern_question,
      correct_choice(@modern_question).id
    )

    assert_response :success

    assert_equal "correct",
                 response_data["status"]

    assert_step_trace_response

  end


  test "21 incorrect answer returns step trace material" do

    set_step_trace_answer

    start_question(@modern_question)

    submit_answer(
      @modern_question,
      incorrect_choice(@modern_question).id
    )

    assert_response :success

    assert_equal "incorrect",
                 response_data["status"]

    assert_step_trace_response

  end


  test "21 revealed answer returns step trace material" do

    set_step_trace_answer

    start_question(@modern_question)

    submit_answer(@modern_question, 0)

    assert_response :success

    assert_equal "revealed",
                 response_data["status"]

    assert_step_trace_response

  end


  test "21 invalid step trace is safely handled" do

    data = step_trace_answer_blocks

    block = data.fetch("blocks").find do |item|
      item["type"] == "step_trace"
    end

    block.fetch("steps")[1]["targets"] = [
      {"line" => 999}
    ]

    set_step_trace_answer(data)

    start_question(@modern_question)

    submit_answer(@modern_question, 0)

    assert_response :success

    document = explanation_document

    assert_empty document.css(
      "[data-material-step-trace]"
    )

    assert_operator document.css(
      ".material-render-error"
    ).length, :>=, 1

  end


  test "21 structured explanation combines code link and step trace" do

    data = structured_answer_blocks

    principles = data.fetch("blocks")[1].fetch("blocks")

    code_link = code_link_answer_blocks.fetch("blocks").find do |item|
      item["type"] == "code_link"
    end

    step_trace = step_trace_answer_blocks.fetch("blocks").find do |item|
      item["type"] == "step_trace"
    end

    # 原則②：文章・コード連動型教材
    principles[1].fetch("blocks") << code_link

    # 原則③：ステップ実行型教材
    principles[2].fetch("blocks") << step_trace

    set_step_trace_answer(data)

    start_question(@modern_question)

    assert_empty_commentary_area

    assert_select "[data-material-code-link]",
                  count: 0

    assert_select "[data-material-step-trace]",
                  count: 0

    submit_answer(
      @modern_question,
      correct_choice(@modern_question).id
    )

    assert_response :success

    assert_equal "correct",
                 response_data["status"]

    document = explanation_document

    (1..4).each do |number|

      assert_equal 1,
        document.css(
          ".quiz-structured-section#{number}"
        ).length

    end

    section = document.at_css(
      ".quiz-structured-section2"
    )

    assert section

    assert_equal 1,
      section.css("[data-material-code-link]").length

    assert_equal 1,
      section.css("[data-material-step-trace]").length

    assert_step_trace_response

  end

  private


  # ==========================================
  # SP-08 ステップ実行型教材テスト用共通処理
  # ==========================================

  def step_trace_answer_blocks

    JSON.parse(
      File.read(
        Rails.root.join(
          "test",
          "fixtures",
          "materials",
          "PB07_SIM07B.json"
        ),
        encoding: "UTF-8"
      )
    )

  end


  def set_step_trace_answer(data = step_trace_answer_blocks)

    answer = Answer.find_by!(
      question_id: @modern_question.id
    )

    answer.update!(
      content_blocks: data
    )

  end


  def assert_step_trace_response

    document = explanation_document

    roots = document.css(
      "[data-material-step-trace]"
    )

    assert_equal 1, roots.length

    root = roots.first

    assert_includes root.text,
                    "2つの変数の値を入れ替えよう"

    assert_equal 4,
      root.css(
        ".material-step-trace-state"
      ).length

    assert_equal 12,
      root.css(
        ".material-step-trace-variable"
      ).length

    assert_equal 3,
      root.css(
        ".material-step-trace-arrow"
      ).length

    assert_equal 4,
      root.css(
        "[data-step-trace-action]"
      ).length

    assert_equal 3,
      root.css(
        ".material-code-line"
      ).length

    assert_equal 1,
      root.css(
        "[data-step-trace-table]"
      ).length

    assert_equal 4,
      root.css(
        "[data-step-trace-table] tbody tr"
      ).length

    assert_equal 3,
      root.css(
        ".material-table-highlight--focus"
      ).length

    assert root.at_css(
      "[data-step-trace-controls][hidden]"
    )

    assert_empty document.css(
      ".material-render-error"
    )

  end

  # ==========================================
  # SP-07-G 操作教材テスト用共通処理
  # ==========================================

  def code_link_answer_blocks

    JSON.parse(
      File.read(
        Rails.root.join(
          "test",
          "fixtures",
          "materials",
          "PB07_SIM07A.json"
        ),
        encoding: "UTF-8"
      )
    )

  end


  def assert_code_link_response

    document = explanation_document

    roots = document.css(
      "[data-material-code-link]"
    )

    assert_equal 1, roots.length

    root = roots.first

    assert_equal "save_temp",
                 root["data-initial-item"]

    assert_equal 6,
                 root.css(
                   "[data-code-link-item]"
                 ).length

    assert_equal 6,
                 root.css(
                   "[data-code-link-explanation]"
                 ).length

    assert_equal 11,
                 root.css(
                   ".material-code-line"
                 ).length

    assert_includes root.text,
                    "2つの変数の値を入れ替える"

    assert_equal 0,
                 document.css(
                   ".material-render-error"
                 ).length

  end

  # ==========================================
  # 共通処理：テスト用教材の作成
  # ==========================================

  def create_test_question(genre:, modern:)

    question = Question.create!(

      genre_id: genre.id,

      level_id: @level.id,

      text: modern ?
        "新方式のテスト問題" :
        "従来方式のテスト問題",

      content_blocks: modern ?
        modern_question_blocks : nil

    )

    4.times do |index|

      Choice.create!(

        question_id: question.id,

        choice: "テスト選択肢#{index + 1}",

        is_answer: index.zero?,

        commentary: "TEST_SECRET_COMMENTARY_#{index + 1}",

        content_blocks: modern ?
          material_document(
            {
              "type" => "code",
              "language" => "pseudocode",
              "lines" => [
                "Sum = #{index + 1}"
              ]
            }
          ) : nil,

        commentary_blocks: modern ?
          material_document(
            {
              "type" => "text",
              "content" => "新方式の選択肢解説#{index + 1}"
            }
          ) : nil

      )

    end

    Answer.create!(

      question_id: question.id,

      answer: "TEST_SECRET_ANSWER",

      content_blocks: modern ?
        modern_answer_blocks : nil

    )

    question

  end

  # ==========================================
  # 共通処理：教材データ
  # ==========================================

  def material_document(*blocks)

    {
      "version" => 1,
      "blocks" => blocks
    }

  end

  def modern_question_blocks

    material_document(

      {
        "type" => "text",
        "content" => "配列の合計を求めなさい。"
      },

      {
        "type" => "table",
        "style" => "array",
        "rows" => [
          [10, 20, 30]
        ]
      },

      {
        "type" => "code",
        "language" => "pseudocode",
        "lines" => [
          "Data = [10, 20, 30]",
          "Sum = 0",
          "i を 0 から 2 まで 1 ずつ増やしながら繰り返す:",
          "    Sum = Sum + Data[i]"
        ]
      }

    )

  end

  def structured_answer_blocks

    section_titles =
      Materials::ExplanationDocument::SECTION_TITLES

    principle_titles =
      Materials::ExplanationDocument::PRINCIPLE_TITLES

    principles = principle_titles.map do |id, title|

      {
        "type" => "section",

        "title" => title,

        "collapsible" => false,

        "blocks" => [
          {
            "type" => "text",
            "content" => "#{id}のテスト解説"
          }
        ]

      }

    end

    {

      "version" => 1,

      "explanation_layout" => "four_principles",

      "blocks" => [

        {
          "type" => "section",

          "title" => section_titles.fetch("section1"),

          "collapsible" => false,

          "blocks" => [
            {
              "type" => "text",
              "content" => "TEST_STRUCTURED_SECRET"
            }
          ]
        },

        {
          "type" => "section",

          "title" => section_titles.fetch("section2"),

          "collapsible" => true,

          "initially_open" => false,

          "blocks" => principles
        },

        {
          "type" => "section",

          "title" => section_titles.fetch("section4"),

          "collapsible" => true,

          "initially_open" => false,

          "blocks" => [
            {
              "type" => "text",
              "content" => "一般化のテスト解説"
            }
          ]
        }

      ]

    }

  end

  def modern_answer_blocks

    material_document(

      {
        "type" => "text",
        "format" => "markdown",
        "content" => "**TEST_MODERN_SECRET**"
      },

      {
        "type" => "code",
        "language" => "pseudocode",
        "lines" => [
          "Sum = 60"
        ]
      },

      {
        "type" => "table",
        "style" => "trace",
        "headers" => ["i", "Sum"],
        "rows" => [
          [0, 10],
          [1, 30],
          [2, 60]
        ]
      }

    )

  end

  # ==========================================
  # 共通処理：出題
  # ==========================================

  def start_question(question)

    post ask_questions_path, params: {

      mode: "basic",

      genre: {
        genre_ids: [question.genre_id.to_s]
      },

      level: {
        level_ids: [question.level_id.to_s]
      }

    }

    assert_response :success

    assert_select(
      "#button-list .buttons[data-question-id='#{question.id}']",
      count: 4
    )

  end

  # ==========================================
  # 共通処理：解答
  # ==========================================

  def submit_answer(question, choice_id)

    post check_questions_path, params: {

      question_id: question.id,

      choice_id: choice_id

    }

  end

  def correct_choice(question)

    question.choices.find_by!(
      is_answer: true
    )

  end

  def incorrect_choice(question)

    question.choices.find_by!(
      is_answer: false
    )

  end


  # ==========================================
  # 共通処理：レスポンス解析
  # ==========================================
  def assert_empty_commentary_area

    document = Nokogiri::HTML(response.body)

    commentary_areas =
      document.css("#commentaryArea")

    assert_equal 1,
                 commentary_areas.length,
                 "解説領域は1つだけ存在する必要があります。"

    commentary_area = commentary_areas.first

    assert_empty commentary_area.element_children,
                 "解答前の解説領域にHTML要素が存在します。"

    assert_empty commentary_area.inner_html.strip,
                 "解答前の解説領域に内容が存在します。"

  end

  def response_data

    JSON.parse(response.body)

  end

  def explanation_document

    Nokogiri::HTML.fragment(
      response_data.fetch("explanation_html")
    )

  end

  # ==========================================
  # 共通処理：成績確認
  # ==========================================

  def finish_exercise

    post next_question_questions_path

    assert_redirected_to score_questions_path

    follow_redirect!

    assert_response :success

  end

  def assert_score(total, correct)

    assert_select "span",
                  text: "全#{total}問中、"

    assert_select "span.h5.text-success",
                  text: /#{correct}問正解/

  end

end