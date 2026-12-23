require "test_helper"
require "json"
require "minitest/mock"

class RegistrationImporterTest < ActiveSupport::TestCase
  setup do
    @genre = Genre.create!(name: "登録テスト")
    @level = Level.create!(name: "登録テスト")
    @data = JSON.parse(File.read(
      Rails.root.join("test/fixtures/materials/registration/sample.json"),
      encoding: "UTF-8"
    ))
    @legacy = Question.create!(
      genre: @genre, level: @level, text: "従来教材"
    )
  end

  test "dry run never writes any material records" do
    before = counts
    result = importer([@data]).call
    assert_equal true, result[:dry_run]
    assert_equal 1, result[:material_count]
    assert_equal 5, result[:choice_count]
    assert_equal [], result[:question_ids]
    assert_equal before, counts
  end

  test "apply creates unpublished grouped material with actual grading" do
    before = counts
    result = importer([@data]).call(dry_run: false)
    assert_equal false, result[:dry_run]
    question = Question.find(result[:question_ids].first)
    assert_nil question.published_at
    assert_equal @genre.id, question.genre_id
    assert_equal @level.id, question.level_id
    assert_equal @data["response_spec"], question.response_spec
    assert_equal @data["answer"]["content_blocks"], question.answer.content_blocks
    assert_equal @data["answer"]["correct_responses"], question.answer.correct_responses
    assert_equal 5, question.choices.count
    assert_equal before.zip([1, 5, 1]).map { |n, d| n + d }, counts
    assert Question.legacy_materials.exists?(@legacy.id)
    refute Question.legacy_materials.exists?(question.id)
    refute Question.published_preexam_materials.exists?(question.id)
    result = Preexam::Grader.new(question).grade("A" => "0", "B" => "1", "C" => "1")
    assert_equal true, result[:fully_correct]
    assert_equal 100.0, result[:correct_rate]
    partial = Preexam::Grader.new(question).grade("A" => "1", "B" => "1", "C" => "1")
    assert_equal 66.7, partial[:correct_rate]
  end

  test "duplicate within batch is rejected before any writes" do
    before = counts
    assert_raises(Materials::RegistrationImporter::InvalidBatch) do
      importer([@data, @data.deep_dup]).call(dry_run: false)
    end
    assert_equal before, counts
  end

  test "existing material is not updated by importing again" do
    importer([@data]).call(dry_run: false)
    existing = Question.find_by!(material_series: @data["material_series"], material_code: @data["material_code"])
    before = counts
    replacement = @data.deep_dup
    replacement["material_title"] = "上書きされてはならないタイトル"
    assert_raises(Materials::RegistrationImporter::InvalidBatch) do
      importer([replacement]).call(dry_run: false)
    end
    assert_equal before, counts
    assert_equal @data["material_title"], existing.reload.material_title
  end

  test "one invalid document prevents the whole batch" do
    invalid = second_material
    invalid["answer"]["correct_responses"]["C"] = "99"
    before = counts
    assert_raises(Materials::RegistrationImporter::InvalidBatch) do
      importer([@data, invalid]).call(dry_run: false)
    end
    assert_equal before, counts
  end

  test "post registration grader failure rolls back all records" do
    before = counts
    original = Preexam::Grader.method(:new)
    factory = lambda do |question|
      grader = original.call(question)
      if question.material_code == "PB02"
        grader.define_singleton_method(:validate_material!) do
          raise Preexam::Grader::InvalidMaterial, "テスト用の登録後エラー"
        end
      end
      grader
    end
    Preexam::Grader.stub(:new, factory) do
      assert_raises(Preexam::Grader::InvalidMaterial) do
        importer([@data, second_material]).call(dry_run: false)
      end
    end
    assert_equal before, counts
    refute Question.preexam_materials.where(material_code: %w[PB01 PB02]).exists?
  end

  test "batch apply creates all valid materials" do
    before = counts
    result = importer([@data, second_material]).call(dry_run: false)
    assert_equal 2, result[:material_count]
    assert_equal 2, result[:question_ids].length
    assert_equal before.zip([2, 10, 2]).map { |n, d| n + d }, counts
  end

  test "invalid master id is rejected without any writes" do
    before = counts
    assert_raises(Materials::RegistrationImporter::InvalidBatch) do
      Materials::RegistrationImporter.new([@data], genre_id: -1, level_id: @level.id).call
    end
    assert_equal before, counts
  end

  private

  def importer(data)
    Materials::RegistrationImporter.new(data, genre_id: @genre.id, level_id: @level.id)
  end

  def counts
    [Question.count, Choice.count, Answer.count]
  end

  def second_material
    @data.deep_dup.merge("material_code" => "PB02")
  end
end
