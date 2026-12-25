require "test_helper"
require "json"

class PreexamMaterialsControllerTest <
  ActionDispatch::IntegrationTest

  setup do

    @genre = Genre.create!(name: "直前対策画面テスト")
    @level = Level.create!(name: "直前対策画面テスト")

    @published = create_material("TESTPUB", 1.day.ago)
    @draft = create_material("TESTDRAFT", nil)
    @future = create_material("TESTFUTURE", 1.day.from_now)

    @legacy = Question.create!(
      genre_id: @genre.id,
      level_id: @level.id,
      text: "従来教材"
    )

  end

  test "index only lists published materials" do

    get preexam_materials_path

    assert_response :success

    assert_includes response.body, "TESTPUB"
    assert_not_includes response.body, "TESTDRAFT"
    assert_not_includes response.body, "TESTFUTURE"

  end

  test "show displays blanks and choices without answers" do

    get preexam_material_path(@published)

    assert_response :success

    assert_select '[data-blank-id="A"]', count: 2
    assert_select '[data-preexam-blank]', count: 3

    assert_select 'input[name="responses[A]"]' do |inputs|
      assert_equal %w[0 1 2],
                   inputs.map { |input| input["value"] }
    end

    assert_not_includes response.body, "SECRET_ANSWER"
    assert_not_includes response.body, "SECRET_COMMENTARY"

  end

  test "unpublished and legacy materials cannot be accessed" do

    [@draft, @future, @legacy].each do |material|

      get preexam_material_path(material)
      assert_response :not_found

      post grade_preexam_material_path(material),
           params: {
             responses: {
               "A" => "1",
               "B" => "0",
               "C" => "3"
             }
           }

      assert_response :not_found

    end

  end

  test "all correct answers return full score" do

    post grade_preexam_material_path(@published),
         params: {
           responses: {
             "A" => "1",
             "B" => "0",
             "C" => "3"
           }
         }

    assert_response :success

    assert_select "#preexam-result", text: /100.0%/

  end

  test "partial answers return partial score" do

    post grade_preexam_material_path(@published),
         params: {
           responses: {
             "A" => "1",
             "B" => "0",
             "C" => "1"
           }
         }

    assert_response :success

    assert_select "#preexam-result", text: /66.7%/

  end

  test "missing responses are rejected" do

    post grade_preexam_material_path(@published),
         params: {
           responses: { "A" => "1" }
         }

    assert_response :unprocessable_entity

    assert_select "#preexam-result", count: 0

    assert_not_includes response.body, "SECRET_ANSWER"

  end

  test "invalid options are rejected" do

    post grade_preexam_material_path(@published),
         params: {
           responses: {
             "A" => "1",
             "B" => "0",
             "C" => "2"
           }
         }

    assert_response :unprocessable_entity

    assert_select "#preexam-result", count: 0

  end

  test "broken material data is safely rejected" do

    @published.update!(response_spec: nil)

    get preexam_material_path(@published)

    assert_response :unprocessable_entity

    assert_not_includes response.body, "SECRET_ANSWER"

  end

  test "correct submission displays explanations" do

    post grade_preexam_material_path(@published),
        params: {
          responses: {
            "A" => "1",
            "B" => "0",
            "C" => "3"
          }
        }

    assert_response :success

    assert_select "#preexam-explanation", count: 1

    assert_select "#preexam-choice-explanations", count: 1

    assert_includes response.body, "SECRET_ANSWER"

    assert_includes response.body, "SECRET_COMMENTARY"

  end


  test "incorrect submission also displays explanations" do

    post grade_preexam_material_path(@published),
        params: {
          responses: {
            "A" => "0",
            "B" => "1",
            "C" => "1"
          }
        }

    assert_response :success

    assert_select "#preexam-result", text: /0.0%/

    assert_select "#preexam-explanation", count: 1

    assert_includes response.body, "SECRET_ANSWER"

    assert_includes response.body, "SECRET_COMMENTARY"

  end


  test "invalid submission does not display explanations" do

    post grade_preexam_material_path(@published),
        params: {
          responses: {
            "A" => "1",
            "B" => "0",
            "C" => "2"
          }
        }

    assert_response :unprocessable_entity

    assert_select "#preexam-explanation", count: 0

    assert_not_includes response.body, "SECRET_ANSWER"

    assert_not_includes response.body, "SECRET_COMMENTARY"

  end


  test "structured explanation is displayed after grading" do

    document = Materials::ExplanationDocument

    principles = document::PRINCIPLE_TITLES.values.map do |title|

      {
        "type" => "section",
        "title" => title,
        "collapsible" => true,
        "initially_open" => false,
        "blocks" => [
          {
            "type" => "text",
            "content" => "STRUCTURED_PRINCIPLE"
          }
        ]
      }

    end

    @published.answer.update!(
      content_blocks: {
        "version" => 1,
        "explanation_layout" => "four_principles",
        "blocks" => [
          {
            "type" => "section",
            "title" => document::SECTION_TITLES["section1"],
            "collapsible" => false,
            "blocks" => [
              {
                "type" => "text",
                "content" => "STRUCTURED_POINT"
              }
            ]
          },
          {
            "type" => "section",
            "title" => document::SECTION_TITLES["section2"],
            "collapsible" => true,
            "initially_open" => false,
            "blocks" => principles
          },
          {
            "type" => "section",
            "title" => document::SECTION_TITLES["section4"],
            "collapsible" => true,
            "initially_open" => false,
            "blocks" => [
              {
                "type" => "text",
                "content" => "STRUCTURED_SUMMARY"
              }
            ]
          }
        ]
      }
    )

    get preexam_material_path(@published)

    assert_response :success

    assert_not_includes response.body, "STRUCTURED_POINT"
    assert_not_includes response.body, "STRUCTURED_PRINCIPLE"
    assert_not_includes response.body, "STRUCTURED_SUMMARY"

    post grade_preexam_material_path(@published),
        params: {
          responses: {
            "A" => "1",
            "B" => "0",
            "C" => "3"
          }
        }

    assert_response :success

    assert_select "#preexam-explanation", count: 1

    assert_includes response.body, "STRUCTURED_POINT"
    assert_includes response.body, "STRUCTURED_PRINCIPLE"
    assert_includes response.body, "STRUCTURED_SUMMARY"

    assert_select "#preexam-choice-explanations", count: 1

  end

  # P-5-01F
  test "practice PP03 renders four pages inside a single response form" do
    material, data = create_pp03_for_test
    get preexam_material_path(material)
    assert_response :success
    assert_select "#preexam-answer-form", count: 1
    assert_select "[data-preexam-page]", count: 4 do |pages|
      assert_equal [3, 4, 5, 3],
                   pages.map { |page| page.css("[data-preexam-blank]").length }
    end
    assert_select "[data-preexam-intro]", count: 1
    assert_select "[data-preexam-page-jump]", count: 4
    assert_select "[data-preexam-previous]", count: 1
    assert_select "[data-preexam-next]", count: 1
    assert_select "#preexam-submit", count: 1
    assert_select "#preexam-answer-form input[type=radio]" do |inputs|
      expected = data["response_spec"]["blanks"].map { |blank| "responses[#{blank["id"]}]" }
      assert_equal expected.sort, inputs.map { |input| input["name"] }.uniq.sort
      assert_equal inputs.size, inputs.map { |input| input["id"] }.uniq.size
      assert inputs.none? { |input| input["disabled"] }
    end
    assert_select "#preexam-explanation", count: 0
    assert_select "#preexam-choice-explanations", count: 0
  end

  test "practice PP03 uses the existing grader for all subquestions" do
    material, data = create_pp03_for_test
    correct = data["answer"]["correct_responses"]
    post grade_preexam_material_path(material), params: { responses: correct }
    assert_response :success
    assert_select "#preexam-result", text: /100.0%/
    assert_select "#preexam-explanation", count: 1
  end

  test "practice PP03 rejects missing answers and keeps earlier answers checked" do
    material, data = create_pp03_for_test
    answer = data["answer"]["correct_responses"]["A"]
    post grade_preexam_material_path(material),
         params: { responses: { "A" => answer } }
    assert_response :unprocessable_entity
    assert_select "[data-preexam-page]", count: 4
    assert_select "[data-preexam-restore]", count: 1
    assert_select 'input[name="responses[A]"][checked]', count: 1 do |inputs|
      assert_equal answer, inputs.first["value"]
    end
    assert_select "#preexam-result", count: 0
    assert_select "#preexam-explanation", count: 0
  end

  test "basic material keeps its existing single screen" do
    get preexam_material_path(@published)
    assert_response :success
    assert_select "[data-preexam-pages]", count: 0
    assert_select "[data-preexam-blank]", count: 3
    assert_select "#preexam-submit", count: 1
  end

  test "practice with no explicit numbered heading keeps the single screen" do
    @published.update!(material_series: "preexam_2027_practice")
    get preexam_material_path(@published)
    assert_response :success
    assert_select "[data-preexam-pages]", count: 0
    assert_select "[data-preexam-blank]", count: 3
  end

  private

  def create_pp03_for_test
    data = JSON.parse(
      File.read(Rails.root.join("db/materials/preexam/PP03.json"), encoding: "bom|utf-8")
    )
    question = Question.create!(
      genre_id: @genre.id,
      level_id: @level.id,
      text: data["question"]["text"],
      material_code: "TESTPP03",
      material_title: data["material_title"],
      material_series: "preexam_2027_practice",
      material_difficulty: data["material_difficulty"],
      published_at: 1.day.ago,
      content_blocks: data["question"]["content_blocks"],
      response_spec: data["response_spec"]
    )
    data["choices"].each do |choice|
      question.choices.create!(
        answer_group_key: choice["answer_group_key"],
        option_key: choice["option_key"],
        choice: choice["choice"],
        content_blocks: choice["content_blocks"],
        commentary: choice["commentary"],
        commentary_blocks: choice["commentary_blocks"],
        is_answer: false
      )
    end
    Answer.create!(
      question_id: question.id,
      answer: data["answer"]["answer"],
      correct_responses: data["answer"]["correct_responses"],
      content_blocks: data["answer"]["content_blocks"]
    )
    [question, data]
  end

  def create_material(code, published_at)

    question = Question.create!(
      genre_id: @genre.id,
      level_id: @level.id,
      text: "テスト教材",
      material_code: code,
      material_title: code,
      material_series: "preexam_2027_basic",
      material_difficulty: 2,
      published_at: published_at,

      response_spec: {
        "version" => 1,
        "blanks" => [
          {
            "id" => "A",
            "label" => "ア",
            "answer_group_key" => "G01"
          },
          {
            "id" => "B",
            "label" => "イ",
            "answer_group_key" => "G01"
          },
          {
            "id" => "C",
            "label" => "ウ",
            "answer_group_key" => "G02"
          }
        ]
      },

      content_blocks: {
        "version" => 1,
        "blocks" => [
          {
            "type" => "code",
            "language" => "pseudocode",
            "lines" => [
              "X = {{blank:A}}",
              "Y = {{blank:B}}",
              "Z = {{blank:C}}",
              "W = {{blank:A}}"
            ],
            "blanks" => [
              { "id" => "A", "label" => "ア" },
              { "id" => "B", "label" => "イ" },
              { "id" => "C", "label" => "ウ" }
            ]
          }
        ]
      }

    )

    {
      "G01" => %w[2 0 1],
      "G02" => %w[3 0 1]
    }.each do |group, options|

      options.each do |option|

        Choice.create!(
          question_id: question.id,
          choice: "選択肢#{option}",
          answer_group_key: group,
          option_key: option,
          commentary: "SECRET_COMMENTARY",
          is_answer: false
        )

      end

    end

    Answer.create!(
      question_id: question.id,
      answer: "SECRET_ANSWER",
      correct_responses: {
        "A" => "1",
        "B" => "0",
        "C" => "3"
      }
    )

    question

  end

end