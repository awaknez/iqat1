require "test_helper"
require "json"

class RegistrationValidatorTest < ActiveSupport::TestCase
  setup do
    @data = JSON.parse(File.read(
      Rails.root.join("test/fixtures/materials/registration/sample.json"),
      encoding: "UTF-8"
    ))
  end

  test "sample is valid" do
    validator = Materials::RegistrationValidator.new(@data)
    assert validator.valid?, validator.errors.inspect
  end

  test "same blank can occur multiple times across blocks" do
    @data["question"]["content_blocks"]["blocks"] << {
      "type" => "text", "content" => "再掲：{{blank:A}}",
      "blanks" => [{ "id" => "A", "label" => "ア" }]
    }
    validator = Materials::RegistrationValidator.new(@data)
    assert validator.valid?, validator.errors.inspect
  end

  test "practice series accepts PP01" do
    @data["material_series"] = "preexam_2027_practice"
    @data["material_code"] = "PP01"
    validator = Materials::RegistrationValidator.new(@data)
    assert validator.valid?, validator.errors.inspect
  end

  test "series and code must match" do
    @data["material_code"] = "PP01"
    assert_invalid "material_code"
  end

  test "material difficulty is integer from one to five" do
    @data["material_difficulty"] = 6
    assert_invalid "material_difficulty"
  end

  test "publication cannot be set from JSON" do
    @data["published_at"] = "2026-12-25"
    assert_invalid "document.published_at"
  end

  test "unknown blank in response spec is rejected" do
    @data["response_spec"]["blanks"][0]["id"] = "D"
    assert_invalid "response_spec.blanks"
  end

  test "mismatched blank label is rejected" do
    @data["response_spec"]["blanks"][0]["label"] = "エ"
    assert_invalid "response_spec.blanks"
  end

  test "duplicate blank id is rejected" do
    @data["response_spec"]["blanks"] << @data["response_spec"]["blanks"][0].dup
    assert_invalid "response_spec.blanks[3].id"
  end

  test "duplicate group and option pair is rejected" do
    @data["choices"] << @data["choices"][0].dup
    assert_invalid "choices[5].option_key"
  end

  test "extra choice group is rejected" do
    @data["choices"][0]["answer_group_key"] = "G99"
    assert_invalid "choices"
  end

  test "correct option must exist in the blank group" do
    @data["answer"]["correct_responses"]["C"] = "2"
    assert_invalid "answer.correct_responses.C"
  end

  test "correct options must be strings including zero" do
    @data["answer"]["correct_responses"]["A"] = 0
    assert_invalid "answer.correct_responses.A"
  end

  test "missing correct answer is rejected" do
    @data["answer"]["correct_responses"].delete("A")
    assert_invalid "answer.correct_responses"
  end

  test "invalid renderer data is rejected" do
    @data["question"]["content_blocks"]["version"] = 2
    assert_invalid "question.content_blocks"
  end

  test "missing four principles section is rejected" do
    @data["answer"]["content_blocks"]["blocks"].pop
    assert_invalid "answer.content_blocks"
  end

  test "choice needs explanation text or blocks" do
    @data["choices"][0].delete("commentary")
    assert_invalid "choices[0].commentary"
  end

  test "malformed top level document is rejected" do
    @data = []
    assert_invalid "document"
  end

  private

  def assert_invalid(path)
    validator = Materials::RegistrationValidator.new(@data)
    refute validator.valid?
    assert validator.errors.any? { |error| error[:path].start_with?(path) },
           validator.errors.inspect
  end
end
