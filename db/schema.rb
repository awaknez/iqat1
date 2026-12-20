# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema.define(version: 2026_12_20_101247) do

  # These are extensions that must be enabled in order to support this database
  enable_extension "plpgsql"

  create_table "answers", force: :cascade do |t|
    t.string "answer"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.integer "question_id"
    t.jsonb "content_blocks"
    t.jsonb "correct_responses"
  end

  create_table "choices", force: :cascade do |t|
    t.string "choice"
    t.boolean "is_answer"
    t.integer "question_id"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.text "image"
    t.string "commentary"
    t.jsonb "content_blocks"
    t.jsonb "commentary_blocks"
    t.string "answer_group_key"
    t.string "option_key"
    t.index ["question_id", "answer_group_key", "option_key"], name: "idx_choices_question_group_option", unique: true, where: "((answer_group_key IS NOT NULL) AND (option_key IS NOT NULL))"
  end

  create_table "contacts", force: :cascade do |t|
    t.string "name"
    t.string "email"
    t.string "title"
    t.text "message"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
  end

  create_table "genres", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
  end

  create_table "levels", force: :cascade do |t|
    t.string "name"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
  end

  create_table "questions", force: :cascade do |t|
    t.text "text"
    t.integer "genre_id"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
    t.text "image"
    t.integer "priority_id"
    t.integer "level_id"
    t.text "hint"
    t.jsonb "content_blocks"
    t.string "material_code"
    t.string "material_series"
    t.string "material_title"
    t.integer "material_difficulty"
    t.datetime "published_at"
    t.jsonb "response_spec"
    t.index ["material_series", "material_code"], name: "idx_questions_material_series_code", unique: true, where: "((material_series IS NOT NULL) AND (material_code IS NOT NULL))"
  end

  create_table "visits", force: :cascade do |t|
    t.string "ip_address"
    t.datetime "created_at", precision: 6, null: false
    t.datetime "updated_at", precision: 6, null: false
  end

end
