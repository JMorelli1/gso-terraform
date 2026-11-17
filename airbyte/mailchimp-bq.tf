resource "airbyte_connection" "mailchimp_bigquery" {
  name           = "Mailchimp → BigQuery"
  source_id      = airbyte_source.mailchimp.source_id
  destination_id = airbyte_destination.bigquery.destination_id
  prefix         = "raw_mailchimp_"

  schedule = local.schedule_config

  configurations = {
    streams = [
      {
        name      = "campaigns"
        sync_mode = "incremental_deduped_history"
        selectedFields = [
          {
            fieldPath = [
              "id"
            ]
          },
          {
            fieldPath = [
              "type"
            ]
          },
          {
            fieldPath = [
              "status"
            ]
          },
          {
            fieldPath = [
              "web_id"
            ]
          },
          {
            fieldPath = [
              "settings"
            ]
          },
          {
            fieldPath = [
              "send_time"
            ]
          },
          {
            fieldPath = [
              "recipients"
            ]
          },
          {
            fieldPath = [
              "resendable"
            ]
          },
          {
            fieldPath = [
              "archive_url"
            ]
          },
          {
            fieldPath = [
              "create_time"
            ]
          },
          {
            fieldPath = [
              "emails_sent"
            ]
          },
          {
            fieldPath = [
              "content_type"
            ]
          },
          {
            fieldPath = [
              "report_summary"
            ]
          },
          {
            fieldPath = [
              "delivery_status"
            ]
          },
          {
            fieldPath = [
              "parent_campaign_id"
            ]
          }
        ],
      },
      {
        name      = "reports"
        sync_mode = "incremental_deduped_history"
        selectedFields = [
          {
            fieldPath = [
              "id"
            ]
          },
          {
            fieldPath = [
              "type"
            ]
          },
          {
            fieldPath = [
              "opens"
            ]
          },
          {
            fieldPath = [
              "clicks"
            ]
          },
          {
            fieldPath = [
              "bounces"
            ]
          },
          {
            fieldPath = [
              "list_id"
            ]
          },
          {
            fieldPath = [
              "forwards"
            ]
          },
          {
            fieldPath = [
              "list_name"
            ]
          },
          {
            fieldPath = [
              "send_time"
            ]
          },
          {
            fieldPath = [
              "list_stats"
            ]
          },
          {
            fieldPath = [
              "emails_sent"
            ]
          },
          {
            fieldPath = [
              "preview_text"
            ]
          },
          {
            fieldPath = [
              "subject_line"
            ]
          },
          {
            fieldPath = [
              "unsubscribed"
            ]
          },
          {
            fieldPath = [
              "abuse_reports"
            ]
          },
          {
            fieldPath = [
              "campaign_title"
            ]
          },
          {
            fieldPath = [
              "list_is_active"
            ]
          }
        ],
      }
    ]
  }
}
