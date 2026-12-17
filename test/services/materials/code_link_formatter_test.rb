require "test_helper"

class CodeLinkFormatterTest < ActiveSupport::TestCase

  def setup
    @block = {
      "type" => "code_link",
      "code" => {
        "type" => "code",
        "language" => "pseudocode",
        "lines" => [
          "i を 0 から 3 まで 1 ずつ増やしながら繰り返す:",
          "    Sum = Sum + Data[i]"
        ]
      },
      "items" => [
        {
          "id" => "left",
          "targets" => [
            {
              "line" => 2,
              "text" => "Sum",
              "occurrence" => 1
            }
          ]
        },
        {
          "id" => "right",
          "targets" => [
            {
              "line" => 2,
              "text" => "Sum",
              "occurrence" => 2
            }
          ]
        },
        {
          "id" => "array",
          "targets" => [
            {
              "line" => 2,
              "text" => "Data[i]"
            }
          ]
        },
        {
          "id" => "calculate",
          "targets" => [
            {
              "line" => 2,
              "text" => "Sum + Data[i]"
            }
          ]
        },
        {
          "id" => "whole",
          "targets" => [
            { "line" => 1 }
          ]
        }
      ]
    }
  end

  def test_original_text_is_preserved
    assert_equal "Sum = Sum + Data[i]",
      segments.map { |segment| segment[:text] }.join
  end

  def test_first_occurrence
    assert_equal "Sum",
      highlighted_text("left")

    assert_equal ["left"],
      segments.first[:item_ids]
  end

  def test_second_occurrence
    assert_equal "Sum",
      highlighted_text("right")

    assert_equal ["right", "calculate"],
      segments.find { |segment|
        segment[:item_ids].include?("right")
      }[:item_ids]
  end

  def test_array_expression
    assert_equal "Data[i]",
      highlighted_text("array")
  end

  def test_overlapping_items
    assert_equal "Sum + Data[i]",
      highlighted_text("calculate")
  end

  def test_full_line_does_not_need_segments
    refute formatted.key?(1)
  end

  def test_start_line
    @block["code"]["start_line"] = 10

    @block["items"].each do |item|
      item["targets"].each do |target|
        target["line"] += 9
      end
    end

    assert formatted.key?(11)
    refute formatted.key?(2)
  end

  def test_indent_style_none
    @block["code"]["indent_style"] = "none"

    assert_equal "    Sum = Sum + Data[i]",
      segments.map { |segment| segment[:text] }.join

    assert_equal "Sum",
      highlighted_text("left")
  end

  def test_blank_token_is_preserved
    @block["code"]["lines"][1] =
      "    Sum = {{blank:A}} + Data[i]"

    @block["items"] = [
      @block["items"][0],
      @block["items"][2]
    ]

    assert_equal "Sum = {{blank:A}} + Data[i]",
      segments.map { |segment| segment[:text] }.join

    assert_equal "Data[i]",
      highlighted_text("array")

    assert segments.any? { |segment|
      segment[:text].include?("{{blank:A}}") &&
        segment[:item_ids].empty?
    }
  end

  def test_japanese_text
    @block["code"]["lines"][1] =
      "    合計 = 合計 + 得点"

    @block["items"] = [
      {
        "id" => "previous",
        "targets" => [
          {
            "line" => 2,
            "text" => "合計",
            "occurrence" => 2
          }
        ]
      }
    ]

    assert_equal "合計",
      highlighted_text("previous")

    assert_equal "合計 = 合計 + 得点",
      segments.map { |segment| segment[:text] }.join
  end

  private

  def formatted
    Materials::CodeLinkFormatter.new(@block).format
  end

  def segments
    formatted.fetch(2)
  end

  def highlighted_text(item_id)
    segments.select { |segment|

      segment[:item_ids].include?(item_id)

    }.map { |segment|

      segment[:text]

    }.join
  end

end