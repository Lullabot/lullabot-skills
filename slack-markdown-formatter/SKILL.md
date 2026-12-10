---
name: slack-markdown-formatter
description: "This skill should be used when users request messages, notifications, or content formatted for Slack. Use this skill when the user asks to write, draft, format, or compose messages specifically for Slack, as Slack uses 'mrkdwn' which differs from standard markdown. Also use when users mention Slack Block Kit or rich message formatting for Slack."
---

# Slack Markdown Formatter

## Requirements

No external tools, packages, authentication, or shell access are required to format a supplied message. Slack access is optional for previewing in the intended editor. Sending messages, uploading files, or resolving private workspace IDs requires an authenticated Slack account/integration with permission for the destination. Block Kit Builder is an optional external preview service, not a prerequisite for drafting.

## Safety and review

Formatting produces a draft; it does not authorize sending. A human must review facts, tone, recipients, mentions, links, attachments, and relevant AI disclosure before sharing. Sending/editing a message, uploading a file, or testing notifications is an external mutation requiring explicit destination scope and human review, including every MCP data-changing call. Avoid mass mentions unless the human approves the notification audience.

Messages can expose personal information, private channel IDs, internal URLs, and client material. Keep drafts in an eligible workspace; non-public information requires tools that neither train on nor retain it, confidential information requires specific approval, and personal information requires a specifically approved integrated tool. Never paste private messages into public Block Kit preview tools. Preview with synthetic/public text when possible; a private channel is still a sharing destination. Humans retain final client communication decisions.

## Overview

Slack uses its own markdown variant called "mrkdwn" which differs significantly from standard markdown. This skill provides the correct syntax and best practices for formatting messages that will be displayed properly in Slack.

## When to Use This Skill

Use this skill when:
- User explicitly asks to format a message for Slack
- User requests Slack notifications or Slack messages
- User mentions Slack Block Kit or rich Slack messages
- Converting existing markdown content to Slack format
- User asks about Slack-specific formatting like mentions or channel links

## Core Differences from Standard Markdown

Slack's mrkdwn is NOT standard markdown. Key differences include:

### Text Formatting

**Bold:**
- Standard markdown: `**bold**` or `__bold__`
- Slack: `*bold*` (single asterisks)

**Italic:**
- Standard markdown: `*italic*` or `_italic_`
- Slack: `_italic_` (underscores only)

**Strikethrough:**
- Standard markdown: `~~strikethrough~~`
- Slack: `~strikethrough~` (single tildes)

**Code:**
- Standard markdown: `` `code` `` (backticks)
- Slack: `` `code` `` (backticks - same as standard)

**Code blocks:**
- Standard markdown: ` ```language\ncode\n``` `
- Slack: ` ```\ncode\n``` ` (backticks work, but no language highlighting syntax)

**Blockquotes:**
- Standard markdown: `> quote`
- Slack: `> quote` or `>>> multi-line quote` (same, with special multi-line variant)

### Links

Link syntax depends on where the message goes. Assume it will be pasted into the Slack editor unless it is for the API, a webhook, or Block Kit.

**Pasted into the Slack editor (default):** use standard markdown links. `<url|text>` often does not render when pasted.

```
[link text](https://example.com)
```

**API, webhook, or Block Kit `mrkdwn` fields:** use `<url|text>`, as documented by [Slack’s formatting guide](https://docs.slack.dev/messaging/formatting-message-text/).

```
<https://example.com|link text>
```

**Auto-linking:**
URLs are automatically linked when pasted directly:
```
https://example.com
```

### Lists

**Unordered lists:**
- Standard markdown: `- item` or `* item`
- Slack: Use `- item` (hyphen-dash). Do NOT use bullet character — use `-` instead.

**Ordered lists:**
- Standard markdown: `1. item`
- Slack: Limited support, often better to use bullet points

### Slack-Specific Features

**User mentions:**
```
<@U12345678>  # Mention user by ID
<@username>   # May work in some contexts
```

**Channel mentions:**
```
<#C12345678>  # Link to channel by ID
<#C12345678|channel-name>  # With display name
```

**Special mentions:**
```
<!here>      # Notify active users in channel
<!channel>   # Notify all channel members
<!everyone>  # Notify all workspace members (use sparingly)
```

**Date formatting:**
```
<!date^1392734382^{date_short}|Feb 18, 2014>
<!date^1392734382^{date_num} {time_secs}>
```

## Unsupported Features

The following standard markdown features DO NOT work in Slack:

- Headings (`#`, `##`, etc.) - Not supported
- Tables - Not supported in mrkdwn
- HTML tags - Not supported
- Nested formatting (e.g., `*bold _and italic_*`)
- Image embedding with `![alt](url)` syntax
- Footnotes
- Task lists with `[ ]` and `[x]`

## Block Kit for Rich Messages

For programmatic message formatting or complex layouts, use Slack's Block Kit instead of mrkdwn. Block Kit provides:

- Structured layouts with sections, dividers, and contexts
- Interactive elements (buttons, select menus, date pickers)
- Rich text blocks with more formatting options
- Images, file attachments, and media

Block Kit messages can embed mrkdwn text in specific text fields using:
```json
{
  "type": "section",
  "text": {
    "type": "mrkdwn",
    "text": "Your *formatted* text here"
  }
}
```

## Workflow for Formatting Slack Messages

### Step 1: Identify the Context
- Is this a simple text message or needs Block Kit?
- Does it need mentions, links, or special formatting?
- Is it user-to-user chat or bot/webhook message?

### Step 2: Apply Slack-Specific Syntax
- Replace `**bold**` with `*bold*`
- Replace `*italic*` with `_italic_`
- Keep `[text](url)` links for text pasted into the Slack editor (the default); use `<url|text>` for API, webhook, or Block Kit `mrkdwn`
- Add Slack mentions using `<@user>` or `<#channel>` format
- Remove unsupported features (headings, tables, etc.)

### Step 3: Consider Context-Specific Formatting
- For notifications: Keep concise, use <!here> or <!channel> appropriately
- For documentation: Use code blocks
- For structured data: Consider Block Kit instead

### Step 4: Test and Validate
- Verify all formatting renders correctly
- Check that mentions and channel links use correct IDs
- Ensure no standard markdown syntax remains
