# MCP tool inventory (aligned with code)

This list mirrors the **FastMCP** tool definitions under [`backend/app/mcp_alt/`](../../backend/app/mcp_alt). Servers are wired together in [`backend/app/mcp_alt/registry.py`](../../backend/app/mcp_alt/registry.py); the LangGraph planner consumes a **dynamic tool catalog** from that registry at runtime. Prompts under `backend/system_prompts/` must stay consistent with these names and parameters.

For HTTP-style MCP invoke, see also [`backend/app/mcp/`](../../backend/app/mcp) (separate code path).

---

### GitHub MCP (`github`) — [`backend/app/mcp_alt/github.py`](../../backend/app/mcp_alt/github.py)

| Tool | Description | Key parameters |
|------|-------------|----------------|
| `github_list_prs` | List pull requests | `owner`, `repo`, `state` (default `open`), `user_id` (runtime) |
| `github_get_pr_details` | PR details | `owner`, `repo`, `pr_number`, `user_id` |
| `github_list_commits` | Commits on default branch if `branch` omitted, else on ref | `owner`, `repo`, `branch` (optional), `user_id` |
| `github_create_issue` | Create issue | `owner`, `repo`, `title`, `body` (optional), `user_id` |
| `github_summarize_pr` | PR diff text for summarization | `owner`, `repo`, `pr_number`, `user_id` |
| `github_get_repo_details` | Repo metadata | `owner`, `repo`, `user_id` |
| `github_list_repo_contents` | Directory listing | `owner`, `repo`, `path` (default `""`), `user_id` |
| `github_add_pr_comment` | Comment on PR | `owner`, `repo`, `pr_number`, `comment`, `user_id` |
| `github_create_pr` | Open PR | `owner`, `repo`, `head`, `base`, `title`, `body` (optional), `user_id` |
| `github_merge_pr` | Merge PR | `owner`, `repo`, `pr_number`, `merge_method` (default `merge`), `user_id` |

All calls use the user’s stored GitHub token from MCP credentials (`user_id` is supplied by the action layer).

---

### Notion MCP (`notion`) — [`backend/app/mcp_alt/notion.py`](../../backend/app/mcp_alt/notion.py)

| Tool | Description | Key parameters |
|------|-------------|----------------|
| `query_database` | Query a database | `database_id`, `page_size` (default 10), `user_id` |
| `create_page` | Create page / DB row | `parent_id`, `title`, `parent_type` (default `page_id`), `content` (optional string), `user_id` |
| `notion_query_pages` | Query with optional filter | `database_id`, `query`, `filter`, `user_id` |
| `notion_create_page` | Create page with block content | `parent_id`, `title`, `content` (optional list of blocks), `user_id` |
| `notion_update_page` | Update page | `page_id`, `title`, `content`, `user_id` |
| `notion_get_agenda` | Structured agenda from page | `page_id`, `user_id` |
| `notion_get_page` | Fetch page | `page_id`, `user_id` |
| `notion_get_database_schema` | DB schema | `database_id`, `user_id` |
| `notion_search` | Workspace search | `query`, `filter_type`, `user_id` |
| `notion_add_comment` | Page comment | `page_id`, `comment`, `user_id` |

---

### Calendar MCP (`calendar`) — [`backend/app/mcp_alt/mcp_calendar.py`](../../backend/app/mcp_alt/mcp_calendar.py)

| Tool | Description | Key parameters |
|------|-------------|----------------|
| `list_events` | List events (RFC3339 window) | `time_min`, `time_max`, `max_results`, `user_id` |
| `detect_overlaps` | Stub overlap check on provided events | `events` (list), `user_id` |
| `calendar_fetch_events` | Primary calendar events | `start_date`, `end_date`, or `date` / `today` / `tomorrow`, `max_results`, `user_id` |
| `calendar_find_free_slots` | Mock free slots | `date`, `duration_minutes`, `user_id` |
| `calendar_create_event` | Create event | `title`, `start_time`, `end_time`, `attendees` (optional), `user_id` |
| `calendar_get_event` | Get one event | `event_id`, `user_id` |
| `calendar_update_event` | Update event | `event_id`, `title`, `start_time`, `end_time`, `user_id` |
| `calendar_delete_event` | Delete event | `event_id`, `user_id` |

---

### Gmail MCP (`gmail`) — [`backend/app/mcp_alt/gmail.py`](../../backend/app/mcp_alt/gmail.py)

| Tool | Description | Key parameters |
|------|-------------|----------------|
| `list_threads` | List threads | `query` (default `is:unread`), `max_results`, `user_id` |
| `gmail_search` | Search messages | `query`, `max_results`, `user_id` |
| `gmail_summarize_threads` | Summarize recent threads | `days_back`, `max_threads`, `user_id` |
| `gmail_get_thread` | Thread by id | `thread_id`, `user_id` |
| `gmail_get_message` | Message by id | `message_id`, `user_id` |
| `gmail_create_draft` | Create draft | `to`, `subject`, `body`, `user_id` |
| `gmail_send_email` | Send mail | `to`, `subject`, `body`, `user_id` |

---

**Deployment:** MCP tools run in the API process (local or **GCP Cloud Run**). See [project-docs/deployment/gcp-cloud-run.md](../deployment/gcp-cloud-run.md).
