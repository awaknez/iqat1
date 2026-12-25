require "test_helper"
require "json"

class Preexam::QuestionPagesTest < ActiveSupport::TestCase
  test "PP03 splits into four pages with all fifteen blanks exactly once" do
    data = JSON.parse(
      File.read(Rails.root.join("db/materials/preexam/PP03.json"), encoding: "bom|utf-8")
    )
    source = data.fetch("question").fetch("content_blocks")
    before = source.deep_dup
    blanks = data.fetch("response_spec").fetch("blanks")
    result = Preexam::QuestionPages.build(source, blanks)

    assert result, "PP03 must support page switching"
    assert_equal [1, 2, 3, 4], result[:pages].map { |page| page[:number] }
    assert_equal [%w[A B C], %w[D E F G], %w[H I J K L], %w[M N O]],
                 result[:pages].map { |page| page[:blanks].map { |blank| blank["id"] } }
    assert_equal 1, result[:intro].size
    assert_equal 2, result[:pages][2][:blocks].count { |block| block["type"] == "heading" }
    assert_equal source["blocks"].size,
                 result[:intro].size + result[:pages].sum { |page| page[:blocks].size + 1 }
    assert_equal before, source
  end

  test "same blank may repeat in one subquestion" do
    result = build_pages([heading(1), text("A"), text("A"), heading(2), text("B")])
    assert result
    assert_equal [%w[A], %w[B]],
                 result[:pages].map { |page| page[:blanks].map { |blank| blank["id"] } }
  end

  test "blank definition in shared introduction falls back" do
    assert_nil build_pages([text("A"), heading(1), text("A"), heading(2), text("B")])
  end

  test "blank repeated in different subquestions falls back" do
    assert_nil build_pages([heading(1), text("A"), heading(2), text("A"), text("B")])
  end

  test "missing or nonconsecutive numbered heading falls back" do
    assert_nil build_pages([heading(1), text("A"), text("B")])
    assert_nil build_pages([heading(1), text("A"), heading(3), text("B")])
  end

  test "missing or unexpected blank falls back" do
    assert_nil build_pages([heading(1), text("A"), heading(2), text("C")])
  end

  test "empty subquestion falls back" do
    assert_nil build_pages([
      heading(1), text("A"), text("B"), heading(2),
      { "type" => "text", "content" => "説明のみ" }
    ])
  end

  test "nonstandard numbered heading falls back rather than merge" do
    assert_nil build_pages([
      heading(1), text("A"), heading(2), text("B"),
      { "type" => "heading", "level" => 2, "content" => "問３：別の小問" },
      { "type" => "text", "content" => "説明" }
    ])
  end

  private

  def build_pages(blocks)
    Preexam::QuestionPages.build(
      { "version" => 1, "blocks" => blocks },
      %w[A B].map do |id|
        { "id" => id, "label" => id, "answer_group_key" => "G01" }
      end
    )
  end

  def heading(number)
    { "type" => "heading", "level" => 2, "content" => "問#{number}｜小問" }
  end

  def text(id)
    { "type" => "text", "content" => "{{blank:#{id}}}",
      "blanks" => [{ "id" => id, "label" => id }] }
  end
end
