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

ActiveRecord::Schema[8.1].define(version: 2026_12_22_220000) do
  # These are extensions that must be enabled in order to support this database
  enable_extension "pg_catalog.plpgsql"

  create_table "alerts", force: :cascade do |t|
    t.bigint "charger_id"
    t.bigint "connector_id"
    t.bigint "charging_session_id"
    t.string "kind", null: false
    t.string "error_code"
    t.datetime "opened_at", null: false
    t.datetime "notified_at"
    t.datetime "acknowledged_at"
    t.bigint "acknowledged_by_id"
    t.datetime "resolved_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["acknowledged_by_id"], name: "index_alerts_on_acknowledged_by_id"
    t.index ["charger_id", "connector_id", "kind"], name: "index_alerts_one_open", unique: true, where: "(resolved_at IS NULL)", nulls_not_distinct: true
    t.index ["charger_id"], name: "index_alerts_on_charger_id"
    t.index ["charging_session_id"], name: "index_alerts_on_charging_session_id"
    t.index ["connector_id"], name: "index_alerts_on_connector_id"
    t.index ["opened_at"], name: "index_alerts_on_opened_at"
    t.check_constraint "kind::text = ANY (ARRAY['offline'::character varying, 'fault'::character varying, 'stuck_session'::character varying, 'consumer_behind'::character varying]::text[])", name: "alerts_kind_check"
  end

  create_table "api_tokens", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "name", null: false
    t.string "token_digest", null: false
    t.datetime "last_used_at"
    t.datetime "expires_at"
    t.datetime "revoked_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["token_digest"], name: "index_api_tokens_on_token_digest", unique: true
    t.index ["user_id"], name: "index_api_tokens_on_user_id"
  end

  create_table "audit_logs", force: :cascade do |t|
    t.bigint "user_id"
    t.string "source", null: false
    t.string "action", null: false
    t.string "subject_type"
    t.bigint "subject_id"
    t.jsonb "details", default: {}, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["created_at"], name: "index_audit_logs_on_created_at"
    t.index ["subject_type", "subject_id"], name: "index_audit_logs_on_subject_type_and_subject_id"
    t.index ["user_id"], name: "index_audit_logs_on_user_id"
    t.check_constraint "source::text = ANY (ARRAY['console'::character varying, 'ai'::character varying, 'system'::character varying]::text[])", name: "audit_logs_source_check"
  end

  create_table "bills", force: :cascade do |t|
    t.bigint "charging_session_id", null: false
    t.bigint "customer_id", null: false
    t.bigint "energy_wh", null: false
    t.integer "rate_paise_per_kwh", null: false
    t.integer "energy_paise", null: false
    t.integer "fee_paise", null: false
    t.integer "total_paise", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["charging_session_id"], name: "index_bills_on_charging_session_id", unique: true
    t.index ["customer_id"], name: "index_bills_on_customer_id"
    t.check_constraint "energy_wh >= 0 AND energy_paise >= 0 AND fee_paise >= 0", name: "bills_not_negative_check"
    t.check_constraint "total_paise = (energy_paise + fee_paise)", name: "bills_total_check"
  end

  create_table "charger_events", force: :cascade do |t|
    t.bigint "charger_id", null: false
    t.bigint "connector_id"
    t.string "kind", null: false
    t.string "status"
    t.string "error_code"
    t.string "vendor_error_code"
    t.datetime "occurred_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["charger_id", "occurred_at"], name: "index_charger_events_on_charger_id_and_occurred_at"
    t.index ["connector_id"], name: "index_charger_events_on_connector_id"
    t.check_constraint "kind::text = ANY (ARRAY['boot'::character varying, 'online'::character varying, 'offline'::character varying, 'status'::character varying]::text[])", name: "charger_events_kind_check"
    t.check_constraint "status::text = ANY (ARRAY['Available'::character varying, 'Preparing'::character varying, 'Charging'::character varying, 'SuspendedEVSE'::character varying, 'SuspendedEV'::character varying, 'Finishing'::character varying, 'Reserved'::character varying, 'Unavailable'::character varying, 'Faulted'::character varying]::text[])", name: "charger_events_status_check"
  end

  create_table "chargers", force: :cascade do |t|
    t.bigint "site_id", null: false
    t.string "identity", null: false
    t.string "password_digest", null: false
    t.integer "max_power_w", null: false
    t.string "vendor"
    t.string "model"
    t.string "serial_number"
    t.string "firmware_version"
    t.boolean "online", default: false, null: false
    t.uuid "connection_id"
    t.datetime "last_seen_at"
    t.string "status", default: "Unavailable", null: false
    t.string "error_code"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["identity"], name: "index_chargers_on_identity", unique: true
    t.index ["site_id"], name: "index_chargers_on_site_id"
    t.check_constraint "max_power_w > 0", name: "chargers_max_power_check"
    t.check_constraint "status::text = ANY (ARRAY['Available'::character varying, 'Preparing'::character varying, 'Charging'::character varying, 'SuspendedEVSE'::character varying, 'SuspendedEV'::character varying, 'Finishing'::character varying, 'Reserved'::character varying, 'Unavailable'::character varying, 'Faulted'::character varying]::text[])", name: "chargers_status_check"
  end

  create_table "charging_sessions", force: :cascade do |t|
    t.bigint "connector_id", null: false
    t.bigint "customer_id"
    t.string "id_tag_code", null: false
    t.string "status", default: "active", null: false
    t.datetime "started_at", null: false
    t.datetime "ended_at"
    t.bigint "start_wh", null: false
    t.bigint "latest_wh", null: false
    t.bigint "end_wh"
    t.datetime "energy_increased_at", null: false
    t.integer "rate_paise_per_kwh", null: false
    t.integer "session_fee_paise", null: false
    t.string "stop_reason"
    t.string "review_reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "reviewed_at"
    t.bigint "reviewed_by_id"
    t.index ["connector_id", "id_tag_code", "started_at"], name: "index_charging_sessions_on_start", unique: true
    t.index ["connector_id", "started_at"], name: "index_charging_sessions_on_connector_id_and_started_at"
    t.index ["connector_id"], name: "index_charging_sessions_one_active", unique: true, where: "((status)::text = 'active'::text)"
    t.index ["customer_id"], name: "index_charging_sessions_on_customer_id"
    t.index ["reviewed_by_id"], name: "index_charging_sessions_on_reviewed_by_id"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying, 'completed'::character varying, 'rejected'::character varying]::text[])", name: "charging_sessions_status_check"
  end

  create_table "commands", force: :cascade do |t|
    t.bigint "charger_id", null: false
    t.bigint "connector_id"
    t.bigint "charging_session_id"
    t.bigint "requested_by_id", null: false
    t.string "source", default: "console", null: false
    t.string "kind", null: false
    t.jsonb "payload", default: {}, null: false
    t.uuid "message_id", null: false
    t.string "status", default: "sending", null: false
    t.string "charger_answer"
    t.datetime "expires_at", null: false
    t.datetime "answered_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["charger_id", "created_at"], name: "index_commands_on_charger_id_and_created_at"
    t.index ["charging_session_id"], name: "index_commands_on_charging_session_id"
    t.index ["connector_id"], name: "index_commands_on_connector_id"
    t.index ["message_id"], name: "index_commands_on_message_id", unique: true
    t.index ["requested_by_id"], name: "index_commands_on_requested_by_id"
    t.check_constraint "kind::text = ANY (ARRAY['remote_start'::character varying, 'remote_stop'::character varying, 'reset'::character varying, 'unlock_connector'::character varying]::text[])", name: "commands_kind_check"
    t.check_constraint "source::text = ANY (ARRAY['console'::character varying, 'ai'::character varying]::text[])", name: "commands_source_check"
    t.check_constraint "status::text = ANY (ARRAY['sending'::character varying, 'accepted'::character varying, 'rejected'::character varying, 'timed_out'::character varying]::text[])", name: "commands_status_check"
  end

  create_table "connectors", force: :cascade do |t|
    t.bigint "charger_id", null: false
    t.integer "number", null: false
    t.string "status", default: "Unavailable", null: false
    t.string "error_code"
    t.datetime "status_changed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["charger_id", "number"], name: "index_connectors_on_charger_id_and_number", unique: true
    t.check_constraint "number > 0", name: "connectors_number_check"
    t.check_constraint "status::text = ANY (ARRAY['Available'::character varying, 'Preparing'::character varying, 'Charging'::character varying, 'SuspendedEVSE'::character varying, 'SuspendedEV'::character varying, 'Finishing'::character varying, 'Reserved'::character varying, 'Unavailable'::character varying, 'Faulted'::character varying]::text[])", name: "connectors_status_check"
  end

  create_table "customers", force: :cascade do |t|
    t.string "name", null: false
    t.string "email"
    t.string "phone"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
  end

  create_table "daily_summaries", force: :cascade do |t|
    t.date "day", null: false
    t.jsonb "stats", null: false
    t.text "body", null: false
    t.string "llm_model", null: false
    t.datetime "posted_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["day"], name: "index_daily_summaries_on_day", unique: true
  end

  create_table "failed_messages", force: :cascade do |t|
    t.string "stream_entry_id", null: false
    t.string "charger_identity", null: false
    t.string "action", null: false
    t.jsonb "payload", default: {}, null: false
    t.text "error", null: false
    t.datetime "resolved_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["stream_entry_id"], name: "index_failed_messages_on_stream_entry_id", unique: true
  end

  create_table "id_tags", force: :cascade do |t|
    t.bigint "customer_id", null: false
    t.string "code", limit: 20, null: false
    t.string "status", default: "active", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["code"], name: "index_id_tags_on_code", unique: true
    t.index ["customer_id"], name: "index_id_tags_on_customer_id"
    t.check_constraint "code::text = upper(code::text)", name: "id_tags_code_capitals_check"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying, 'blocked'::character varying]::text[])", name: "id_tags_status_check"
  end

  create_table "meter_values", force: :cascade do |t|
    t.bigint "charging_session_id", null: false
    t.datetime "measured_at", null: false
    t.bigint "energy_wh", null: false
    t.integer "power_w"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["charging_session_id", "measured_at"], name: "index_meter_values_on_charging_session_id_and_measured_at", unique: true
    t.index ["measured_at"], name: "index_meter_values_on_measured_at"
  end

  create_table "pending_actions", force: :cascade do |t|
    t.bigint "charger_id", null: false
    t.bigint "requested_by_id", null: false
    t.string "kind", default: "reset", null: false
    t.jsonb "payload", default: {}, null: false
    t.text "reason", null: false
    t.string "status", default: "pending", null: false
    t.datetime "expires_at", null: false
    t.bigint "approved_by_id"
    t.datetime "approved_at"
    t.bigint "command_id"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["approved_by_id"], name: "index_pending_actions_on_approved_by_id"
    t.index ["charger_id"], name: "index_pending_actions_on_charger_id"
    t.index ["command_id"], name: "index_pending_actions_on_command_id", unique: true
    t.index ["requested_by_id"], name: "index_pending_actions_on_requested_by_id"
    t.check_constraint "kind::text = 'reset'::text", name: "pending_actions_kind_check"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying, 'approved'::character varying, 'declined'::character varying, 'expired'::character varying]::text[])", name: "pending_actions_status_check"
  end

  create_table "sessions", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "ip_address"
    t.string "user_agent"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sessions_on_user_id"
  end

  create_table "sites", force: :cascade do |t|
    t.string "name", null: false
    t.text "address", null: false
    t.integer "power_limit_w"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index "lower((name)::text)", name: "index_sites_on_lower_name", unique: true
    t.check_constraint "power_limit_w > 0", name: "sites_power_limit_check"
  end

  create_table "solid_queue_batch_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "batch_id", null: false
    t.datetime "created_at", null: false
    t.index ["batch_id"], name: "index_solid_queue_batch_executions_on_batch_id"
    t.index ["job_id"], name: "index_solid_queue_batch_executions_on_job_id", unique: true
  end

  create_table "solid_queue_batches", force: :cascade do |t|
    t.string "active_job_batch_id"
    t.string "description"
    t.text "on_finish"
    t.text "on_success"
    t.text "on_failure"
    t.text "metadata"
    t.integer "total_jobs", default: 0, null: false
    t.integer "completed_jobs", default: 0, null: false
    t.integer "failed_jobs", default: 0, null: false
    t.datetime "enqueued_at"
    t.datetime "finished_at"
    t.datetime "failed_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["active_job_batch_id"], name: "index_solid_queue_batches_on_active_job_batch_id", unique: true
    t.index ["finished_at"], name: "index_solid_queue_batches_on_finished_at"
  end

  create_table "solid_queue_blocked_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.string "concurrency_key", null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.index ["concurrency_key", "priority", "job_id"], name: "index_solid_queue_blocked_executions_for_release"
    t.index ["expires_at", "concurrency_key"], name: "index_solid_queue_blocked_executions_for_maintenance"
    t.index ["job_id"], name: "index_solid_queue_blocked_executions_on_job_id", unique: true
  end

  create_table "solid_queue_claimed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.bigint "process_id"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_claimed_executions_on_job_id", unique: true
    t.index ["process_id", "job_id"], name: "index_solid_queue_claimed_executions_on_process_id_and_job_id"
  end

  create_table "solid_queue_failed_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.text "error"
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_failed_executions_on_job_id", unique: true
  end

  create_table "solid_queue_jobs", force: :cascade do |t|
    t.string "queue_name", null: false
    t.string "class_name", null: false
    t.text "arguments"
    t.integer "priority", default: 0, null: false
    t.string "active_job_id"
    t.datetime "scheduled_at"
    t.datetime "finished_at"
    t.string "concurrency_key"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.bigint "batch_id"
    t.index ["active_job_id"], name: "index_solid_queue_jobs_on_active_job_id"
    t.index ["batch_id"], name: "index_solid_queue_jobs_on_batch_id"
    t.index ["class_name"], name: "index_solid_queue_jobs_on_class_name"
    t.index ["finished_at"], name: "index_solid_queue_jobs_on_finished_at"
    t.index ["queue_name", "finished_at"], name: "index_solid_queue_jobs_for_filtering"
    t.index ["scheduled_at", "finished_at"], name: "index_solid_queue_jobs_for_alerting"
  end

  create_table "solid_queue_pauses", force: :cascade do |t|
    t.string "queue_name", null: false
    t.datetime "created_at", null: false
    t.index ["queue_name"], name: "index_solid_queue_pauses_on_queue_name", unique: true
  end

  create_table "solid_queue_processes", force: :cascade do |t|
    t.string "kind", null: false
    t.datetime "last_heartbeat_at", null: false
    t.bigint "supervisor_id"
    t.integer "pid", null: false
    t.string "hostname"
    t.text "metadata"
    t.datetime "created_at", null: false
    t.string "name", null: false
    t.index ["last_heartbeat_at"], name: "index_solid_queue_processes_on_last_heartbeat_at"
    t.index ["name", "supervisor_id"], name: "index_solid_queue_processes_on_name_and_supervisor_id", unique: true
    t.index ["supervisor_id"], name: "index_solid_queue_processes_on_supervisor_id"
  end

  create_table "solid_queue_ready_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_ready_executions_on_job_id", unique: true
    t.index ["priority", "job_id"], name: "index_solid_queue_poll_all"
    t.index ["queue_name", "priority", "job_id"], name: "index_solid_queue_poll_by_queue"
  end

  create_table "solid_queue_recurring_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "task_key", null: false
    t.datetime "run_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_recurring_executions_on_job_id", unique: true
    t.index ["task_key", "run_at"], name: "index_solid_queue_recurring_executions_on_task_key_and_run_at", unique: true
  end

  create_table "solid_queue_recurring_tasks", force: :cascade do |t|
    t.string "key", null: false
    t.string "schedule", null: false
    t.string "command", limit: 2048
    t.string "class_name"
    t.text "arguments"
    t.string "queue_name"
    t.integer "priority", default: 0
    t.boolean "static", default: true, null: false
    t.text "description"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["key"], name: "index_solid_queue_recurring_tasks_on_key", unique: true
    t.index ["static"], name: "index_solid_queue_recurring_tasks_on_static"
  end

  create_table "solid_queue_scheduled_executions", force: :cascade do |t|
    t.bigint "job_id", null: false
    t.string "queue_name", null: false
    t.integer "priority", default: 0, null: false
    t.datetime "scheduled_at", null: false
    t.datetime "created_at", null: false
    t.index ["job_id"], name: "index_solid_queue_scheduled_executions_on_job_id", unique: true
    t.index ["scheduled_at", "priority", "job_id"], name: "index_solid_queue_dispatch_all"
  end

  create_table "solid_queue_semaphores", force: :cascade do |t|
    t.string "key", null: false
    t.integer "value", default: 1, null: false
    t.datetime "expires_at", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["expires_at"], name: "index_solid_queue_semaphores_on_expires_at"
    t.index ["key", "value"], name: "index_solid_queue_semaphores_on_key_and_value"
    t.index ["key"], name: "index_solid_queue_semaphores_on_key", unique: true
  end

  create_table "tariffs", force: :cascade do |t|
    t.bigint "site_id", null: false
    t.integer "rate_paise_per_kwh", null: false
    t.integer "session_fee_paise", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["site_id"], name: "index_tariffs_on_site_id", unique: true
    t.check_constraint "rate_paise_per_kwh > 0", name: "tariffs_rate_check"
    t.check_constraint "session_fee_paise >= 0", name: "tariffs_fee_check"
  end

  create_table "users", force: :cascade do |t|
    t.string "email_address", null: false
    t.string "password_digest", null: false
    t.string "name", null: false
    t.string "role", default: "viewer", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.datetime "alerts_seen_at"
    t.index ["email_address"], name: "index_users_on_email_address", unique: true
    t.check_constraint "role::text = ANY (ARRAY['admin'::character varying, 'operator'::character varying, 'viewer'::character varying]::text[])", name: "users_role_check"
  end

  add_foreign_key "alerts", "chargers"
  add_foreign_key "alerts", "charging_sessions"
  add_foreign_key "alerts", "connectors"
  add_foreign_key "alerts", "users", column: "acknowledged_by_id"
  add_foreign_key "api_tokens", "users"
  add_foreign_key "audit_logs", "users"
  add_foreign_key "bills", "charging_sessions"
  add_foreign_key "bills", "customers"
  add_foreign_key "charger_events", "chargers"
  add_foreign_key "charger_events", "connectors"
  add_foreign_key "chargers", "sites"
  add_foreign_key "charging_sessions", "connectors"
  add_foreign_key "charging_sessions", "customers"
  add_foreign_key "charging_sessions", "users", column: "reviewed_by_id"
  add_foreign_key "commands", "chargers"
  add_foreign_key "commands", "charging_sessions"
  add_foreign_key "commands", "connectors"
  add_foreign_key "commands", "users", column: "requested_by_id"
  add_foreign_key "connectors", "chargers"
  add_foreign_key "id_tags", "customers"
  add_foreign_key "meter_values", "charging_sessions"
  add_foreign_key "pending_actions", "chargers"
  add_foreign_key "pending_actions", "commands"
  add_foreign_key "pending_actions", "users", column: "approved_by_id"
  add_foreign_key "pending_actions", "users", column: "requested_by_id"
  add_foreign_key "sessions", "users"
  add_foreign_key "solid_queue_batch_executions", "solid_queue_batches", column: "batch_id", on_delete: :cascade
  add_foreign_key "solid_queue_batch_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_blocked_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_claimed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_failed_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_ready_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_recurring_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "solid_queue_scheduled_executions", "solid_queue_jobs", column: "job_id", on_delete: :cascade
  add_foreign_key "tariffs", "sites"
end
