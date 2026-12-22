require "test_helper"

class Preexam::GraderTest < ActiveSupport::TestCase

  setup do

    @genre = Genre.create!(name: "採点テスト")
    @level = Level.create!(name: "採点テスト")

    @question = create_material(
      code: "TEST03",
      blanks: [
        blank("A", "ア", "G01"),
        blank("B", "イ", "G01"),
        blank("C", "ウ", "G02")
      ],
      correct: {
        "A" => "1",
        "B" => "1",
        "C" => "0"
      },
      groups: {
        "G01" => %w[0 1 2],
        "G02" => %w[0 1 3]
      }
    )

    @grader = Preexam::Grader.new(@question)

  end

  # 01 全問正解
  test "all blanks are correct" do

    result = @grader.grade(
      "A" => "1",
      "B" => "1",
      "C" => "0"
    )

    assert_equal true, result[:fully_correct]
    assert_equal 3, result[:correct_count]
    assert_equal 3, result[:total_count]
    assert_equal 0, result[:incorrect_count]
    assert_equal 100.0, result[:correct_rate]

  end

  # 02 一部正解
  test "partially correct responses" do

    result = @grader.grade(
      "A" => "1",
      "B" => "2",
      "C" => "0"
    )

    assert_equal false, result[:fully_correct]
    assert_equal 2, result[:correct_count]
    assert_equal 1, result[:incorrect_count]
    assert_equal 66.7, result[:correct_rate]

    assert_equal [true, false, true],
      result[:blank_results].map { |r| r[:correct] }

  end

  # 03 全問不正解
  test "all blanks are incorrect" do

    result = @grader.grade(
      "A" => "0",
      "B" => "2",
      "C" => "3"
    )

    assert_equal false, result[:fully_correct]
    assert_equal 0, result[:correct_count]
    assert_equal 0.0, result[:correct_rate]

  end

  # 04 単一空欄
  test "single blank material" do

    question = create_material(
      code: "TEST01",
      blanks: [blank("A", "ア", "G01")],
      correct: { "A" => "0" },
      groups: { "G01" => %w[0 1 2 3] }
    )

    result = Preexam::Grader.new(question).grade(
      "A" => "0"
    )

    assert_equal true, result[:fully_correct]
    assert_equal 1, result[:total_count]
    assert_equal 100.0, result[:correct_rate]

  end

  # 05 未回答・余分な回答
  test "missing or extra responses are rejected" do

    assert_raises(Preexam::Grader::InvalidResponse) do
      @grader.grade("A" => "1", "B" => "1")
    end

    assert_raises(Preexam::Grader::InvalidResponse) do
      @grader.grade(
        "A" => "1", "B" => "1",
        "C" => "0", "D" => "1"
      )
    end

  end

  # 06 無効な選択肢・異なる解答群
  test "invalid options are rejected" do

    assert_raises(Preexam::Grader::InvalidResponse) do
      @grader.grade(
        "A" => "1", "B" => "1", "C" => "2"
      )
    end

    assert_raises(Preexam::Grader::InvalidResponse) do
      @grader.grade(
        "A" => "99", "B" => "1", "C" => "0"
      )
    end

    assert_raises(Preexam::Grader::InvalidResponse) do
      @grader.grade(
        "A" => 1, "B" => "1", "C" => "0"
      )
    end

  end

  # 07 不正な正解データ
  test "invalid correct response is rejected" do

    @question.answer.update!(
      correct_responses: {
        "A" => "99",
        "B" => "1",
        "C" => "0"
      }
    )

    assert_raises(Preexam::Grader::InvalidMaterial) do
      @grader.validate_material!
    end

  end

  # 08 空欄IDの重複
  test "duplicate blank ids are rejected" do

    @question.update!(
      response_spec: {
        "version" => 1,
        "blanks" => [
          blank("A", "ア", "G01"),
          blank("A", "ア", "G01")
        ]
      }
    )

    assert_raises(Preexam::Grader::InvalidMaterial) do
      @grader.validate_material!
    end

  end

  # 09 正解レコードが存在しない・重複する
  test "missing or duplicate answer is rejected" do

    Answer.create!(
      question_id: @question.id,
      answer: "重複テスト"
    )

    assert_raises(Preexam::Grader::InvalidMaterial) do
      @grader.validate_material!
    end

    Answer.where(question_id: @question.id).delete_all

    assert_raises(Preexam::Grader::InvalidMaterial) do
      @grader.validate_material!
    end

  end

  # 10 従来教材は対象外
  test "legacy material is rejected" do

    @question.update!(material_series: nil)

    assert_raises(Preexam::Grader::InvalidMaterial) do
      @grader.validate_material!
    end

  end

  # 11 15空欄の採点
  test "material with fifteen blanks" do

    labels = %w[ア イ ウ エ オ カ キ ク ケ コ サ シ ス セ ソ]
    ids = ("A".."O").to_a

    blanks = ids.each_with_index.map do |id, index|
      blank(id, labels[index], "G01")
    end

    correct = ids.each_with_object({}) do |id, hash|
      hash[id] = "1"
    end

    question = create_material(
      code: "TEST15",
      blanks: blanks,
      correct: correct,
      groups: { "G01" => %w[0 1 2 3] }
    )

    responses = correct.merge("O" => "2")

    result = Preexam::Grader.new(question).grade(responses)

    assert_equal false, result[:fully_correct]
    assert_equal 15, result[:total_count]
    assert_equal 14, result[:correct_count]
    assert_equal 93.3, result[:correct_rate]

  end

  private

  def blank(id, label, group)
    {
      "id" => id,
      "label" => label,
      "answer_group_key" => group
    }
  end

  def create_material(code:, blanks:, correct:, groups:)

    question = Question.create!(
      genre_id: @genre.id,
      level_id: @level.id,
      text: "採点テスト用教材",
      material_series: "preexam_2027_basic",
      material_code: code,
      response_spec: {
        "version" => 1,
        "blanks" => blanks
      }
    )

    groups.each do |group, option_keys|

      option_keys.each do |option_key|

        Choice.create!(
          question_id: question.id,
          choice: "選択肢#{option_key}",
          answer_group_key: group,
          option_key: option_key,
          is_answer: false
        )

      end

    end

    Answer.create!(
      question_id: question.id,
      answer: "採点テスト用正解",
      correct_responses: correct
    )

    question

  end

end