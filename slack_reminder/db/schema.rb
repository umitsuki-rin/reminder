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

ActiveRecord::Schema[7.1].define(version: 2026_04_22_000001) do
  create_table "group_memberships", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.bigint "group_id", null: false
    t.bigint "user_id", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["group_id", "user_id"], name: "index_group_memberships_on_group_id_and_user_id", unique: true
  end

  create_table "groups", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.bigint "owner_id", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "holidays", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.date "date", null: false
    t.string "name", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["date"], name: "index_holidays_on_date", unique: true
  end

  create_table "remind_job_mappings", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.bigint "remind_id", null: false
    t.string "job_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "user_id"
    t.string "job_type"
  end

  create_table "reminder_times", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.bigint "remind_id", null: false
    t.integer "one_min_before_flag", limit: 1, default: 0
    t.integer "three_min_before_flag", limit: 1, default: 0
    t.integer "five_min_before_flag", limit: 1, default: 0
    t.integer "ten_min_before_flag", limit: 1, default: 0
    t.integer "fifteen_min_before_flag", limit: 1, default: 0
    t.integer "thirty_min_before_flag", limit: 1, default: 0
    t.integer "one_hour_before_flag", limit: 1, default: 0
    t.integer "three_hour_before_flag", limit: 1, default: 0
    t.integer "one_day_before_flag", limit: 1, default: 0
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "at_start_flag", limit: 1, default: 0
  end

  create_table "reminds", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "title", null: false
    t.datetime "start_at", null: false
    t.integer "snooze_flag", limit: 1
    t.integer "snooze_time"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "group_id"
    t.string "recurrence_type", default: "none", null: false
    t.text "recurrence_days_of_week"
    t.integer "recurrence_week_of_month", default: 0
    t.integer "recurrence_day_of_week"
    t.integer "recurrence_day_of_month"
    t.date "recurrence_end_date"
    t.boolean "recurrence_skip_holidays", default: false, null: false
    t.text "memo"
    t.integer "creator_id"
  end

  create_table "users", charset: "utf8mb4", collation: "utf8mb4_0900_ai_ci", force: :cascade do |t|
    t.string "code", null: false
    t.string "name", null: false
    t.string "password_digest", null: false
    t.string "slack_member_id"
    t.integer "auto_remind_delete_flag", limit: 1, default: 1
    t.integer "default_snooze_flag", limit: 1, default: 0
    t.integer "default_snooze_time", default: 5
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.integer "default_one_min_before_flag", limit: 1, default: 0
    t.integer "default_three_min_before_flag", limit: 1, default: 0
    t.integer "default_five_min_before_flag", limit: 1, default: 0
    t.integer "default_ten_min_before_flag", limit: 1, default: 0
    t.integer "default_fifteen_min_before_flag", limit: 1, default: 0
    t.integer "default_thirty_min_before_flag", limit: 1, default: 0
    t.integer "default_one_hour_before_flag", limit: 1, default: 0
    t.integer "default_three_hour_before_flag", limit: 1, default: 0
    t.integer "default_one_day_before_flag", limit: 1, default: 0
    t.boolean "admin", default: false, null: false
    t.string "default_sort", default: "date_asc", null: false
  end

end
