require "test_helper"

class QuestionMaterialSeriesTest < ActiveSupport::TestCase

  setup do
    @genre = Genre.create!(name: "教材分離テスト")
    @level = Level.create!(name: "教材分離テスト")

    attributes = {
      genre_id: @genre.id,
      level_id: @level.id
    }

    @legacy = Question.create!(
      attributes.merge(
        text: "従来教材"
      )
    )

    @draft = Question.create!(
      attributes.merge(
        text: "未公開教材",
        material_series: "preexam_2027_basic",
        material_code: "PB01"
      )
    )

    @published = Question.create!(
      attributes.merge(
        text: "公開済み教材",
        material_series: "preexam_2027_basic",
        material_code: "PB02",
        published_at: 1.day.ago
      )
    )

    @scheduled = Question.create!(
      attributes.merge(
        text: "公開予定教材",
        material_series: "preexam_2027_practice",
        material_code: "PP01",
        published_at: 1.day.from_now
      )
    )
  end

  test "legacy scope excludes preexam materials" do
    assert_equal [@legacy.id],
      Question.legacy_materials
              .where(genre_id: @genre.id)
              .pluck(:id)
  end

  test "preexam scope includes all preexam materials" do
    assert_equal 3,
      Question.preexam_materials
              .where(genre_id: @genre.id)
              .count
  end

  test "published scope excludes drafts and future materials" do
    assert_equal [@published.id],
      Question.published_preexam_materials
              .where(genre_id: @genre.id)
              .pluck(:id)
  end

  test "legacy question selection excludes preexam materials" do
    session = {
      selected_genre_ids: [@genre.id],
      selected_level_ids: [@level.id],
      asked_question_ids: []
    }

    assert_equal @legacy.id,
      Question.selectQuestion(session).id

    session[:asked_question_ids] = [@legacy.id]

    assert_nil Question.selectQuestion(session)
  end

  test "retry excludes preexam materials" do
    session = {
      question_range: [
        @draft.id,
        @published.id,
        @scheduled.id
      ],
      asked_question_ids: []
    }

    assert_nil Question.selectQuestion(session)
  end

  test "legacy printing excludes preexam materials" do
    [1, 2].each do |order|
      questions = Question.selectQuestionByOrder(
        order,
        [@genre.id],
        [@level.id],
        100
      )

      assert_equal [@legacy.id], questions.pluck(:id)
    end
  end

  test "legacy counts exclude preexam materials" do
    counts = Question.calcQuestionsCounts

    assert_equal 1,
      counts[1]["genre_id:#{@genre.id}"]

    assert_equal 1,
      counts[2]["level:#{@level.id}"]
  end

end