CREATE TABLE "email_messages" (
    "message_id"       TEXT PRIMARY KEY,             -- Unique ID for the email message
    "folder_id"        INTEGER NOT NULL,             -- Associated folder ID
    "account_id"       INTEGER NOT NULL,             -- Associated account ID
    "from_addr"        TEXT NOT NULL,                -- Sender's email address
    "to_addrs"         TEXT NOT NULL,                -- Recipient email addresses (comma-separated)
    "cc_addrs"         TEXT,                         -- CC email addresses (comma-separated)
    "bcc_addrs"        TEXT,                         -- BCC email addresses (comma-separated)
    "subject"          TEXT NOT NULL,                -- Subject of the email
    "body_text"        TEXT,                         -- Plain text version of the body
    "body_html"        TEXT,                         -- HTML version of the body
    "sent_date"        TEXT,                         -- ISO 8601 format: Sent date and time
    "received_date"    TEXT,                         -- ISO 8601 format: Received date and time
    "flags"            TEXT,                         -- Flags (e.g., \Seen, \Flagged)
    FOREIGN KEY ("folder_id") REFERENCES "folders"("folder_id") ON DELETE CASCADE,
    FOREIGN KEY ("account_id") REFERENCES "incoming_accounts"("account_id") ON DELETE CASCADE
);

CREATE VIRTUAL TABLE "email_messages_fts" USING fts5(
    "message_id",       -- Unique ID for the email message
    "from_addr",        -- Sender's email address
    "to_addrs",         -- Recipient email addresses (comma-separated)
    "cc_addrs",         -- CC email addresses (comma-separated)
    "bcc_addrs",        -- BCC email addresses (comma-separated)
    "subject",          -- Subject of the email
    "body_text",        -- Plain text version of the body
    "body_html"         -- HTML version of the body
);

CREATE VIRTUAL TABLE "email_attachments_fts" USING fts5(
    "attachment_id",    -- Unique ID for the attachment
    "message_id",       -- Associated email message ID
    "file_name",        -- Name of the attached file
    "mime_type",        -- MIME type of the attachment
    "file_content"      -- Content of the attachment as text (if applicable)
);

CREATE INDEX "idx_email_from_addr" ON "email_messages" ("from_addr");
CREATE INDEX "idx_email_to_addrs" ON "email_messages" ("to_addrs");
CREATE INDEX "idx_email_sent_date" ON "email_messages" ("sent_date");
CREATE INDEX "idx_email_received_date" ON "email_messages" ("received_date");
CREATE INDEX "idx_email_flags" ON "email_messages" ("flags");

CREATE TABLE "email_attachments" (
    "attachment_id"    INTEGER PRIMARY KEY AUTOINCREMENT, -- Unique ID for the attachment
    "message_id"       TEXT NOT NULL,                     -- Associated email message ID
    "file_name"        TEXT NOT NULL,                     -- Name of the attached file
    "mime_type"        TEXT NOT NULL,                     -- MIME type of the attachment
    "file_size"        INTEGER NOT NULL,                  -- Size of the file in bytes
    "file_content"     BLOB,                              -- Binary content of the file
    FOREIGN KEY ("message_id") REFERENCES "email_messages"("message_id")
        ON DELETE CASCADE
);

CREATE INDEX "idx_attachment_message_id" ON "email_attachments" ("message_id");
CREATE INDEX "idx_attachment_file_name" ON "email_attachments" ("file_name");
CREATE INDEX "idx_attachment_mime_type" ON "email_attachments" ("mime_type");

CREATE TABLE "email_headers" (
    "header_id"        INTEGER PRIMARY KEY AUTOINCREMENT, -- Unique ID for the header
    "message_id"       TEXT NOT NULL,                     -- Associated email message ID
    "header_name"      TEXT NOT NULL,                     -- Name of the header (e.g., "X-Custom-Header")
    "header_value"     TEXT NOT NULL,                     -- Value of the header
    FOREIGN KEY ("message_id") REFERENCES "email_messages"("message_id")
        ON DELETE CASCADE
);

CREATE INDEX "idx_header_message_id" ON "email_headers" ("message_id");
CREATE INDEX "idx_header_name" ON "email_headers" ("header_name");

CREATE TABLE "mime_parts" (
    "part_id"          INTEGER PRIMARY KEY AUTOINCREMENT, -- Unique ID for the MIME part
    "message_id"       TEXT NOT NULL,                     -- Associated email message ID
    "parent_part_id"   INTEGER,                           -- Parent MIME part ID (null for top-level parts)
    "mime_type"        TEXT NOT NULL,                     -- MIME type of the part (e.g., "text/plain")
    "content"          BLOB,                              -- Content of the MIME part
    "content_id"       TEXT,                              -- Content ID for inline parts
    "disposition"      TEXT,                              -- Disposition (e.g., "inline", "attachment")
    "file_name"        TEXT,                              -- File name if applicable
    FOREIGN KEY ("message_id") REFERENCES "email_messages"("message_id")
        ON DELETE CASCADE,
    FOREIGN KEY ("parent_part_id") REFERENCES "mime_parts"("part_id")
        ON DELETE CASCADE
);

CREATE INDEX "idx_mime_message_id" ON "mime_parts" ("message_id");
CREATE INDEX "idx_mime_parent_part_id" ON "mime_parts" ("parent_part_id");
CREATE INDEX "idx_mime_mime_type" ON "mime_parts" ("mime_type");
CREATE INDEX "idx_mime_disposition" ON "mime_parts" ("disposition");

CREATE TABLE "incoming_accounts" (
    "account_id"       INTEGER PRIMARY KEY AUTOINCREMENT, -- Unique ID for each incoming account
    "account_name"     TEXT NOT NULL,                     -- Display name for the account
    "protocol"         TEXT CHECK (protocol IN ('IMAP', 'POP3')) NOT NULL, -- Account type
    "server_address"   TEXT NOT NULL,                     -- Mail server address
    "server_port"      INTEGER NOT NULL,                  -- Mail server port
    "username"         TEXT NOT NULL,                     -- Account username
    "connection_security" TEXT CHECK (connection_security IN ('SSL/TLS', 'STARTTLS', 'None')) NOT NULL, -- Connection security type
    "authentication"   TEXT CHECK (authentication IN ('Plaintext', 'CRAM-MD5', 'OAuth2', 'Kerberos', 'NTLM', 'None')) NOT NULL, -- Authentication method
    "check_interval"   INTEGER DEFAULT 15                 -- Check interval in minutes
);

CREATE TABLE "folders" (
    "folder_id"        INTEGER PRIMARY KEY AUTOINCREMENT, -- Unique ID for each folder
    "account_id"       INTEGER NOT NULL,                 -- Associated incoming account ID
    "folder_name"      TEXT NOT NULL,                    -- Name of the folder
    "parent_folder_id" INTEGER,                          -- Parent folder ID (NULL for root folders)
    FOREIGN KEY ("account_id") REFERENCES "incoming_accounts" ("account_id") ON DELETE CASCADE
);

CREATE TABLE "outgoing_servers" (
    "outgoing_id"      INTEGER PRIMARY KEY AUTOINCREMENT, -- Unique ID for outgoing server
    "server_address"   TEXT NOT NULL,                     -- Outgoing mail server address
    "server_port"      INTEGER NOT NULL,                  -- Outgoing mail server port
    "connection_security" TEXT CHECK (connection_security IN ('SSL/TLS', 'STARTTLS', 'None')) NOT NULL, -- Connection security type
    "authentication"   TEXT CHECK (authentication IN ('Plaintext', 'CRAM-MD5', 'OAuth2', 'Kerberos', 'NTLM', 'None')) NOT NULL, -- Authentication method
    "username"         TEXT,                              -- Username for authentication (if applicable)
    "password"         TEXT                               -- Password for authentication (if applicable)
);

CREATE TABLE "identities" (
    "identity_id"      INTEGER PRIMARY KEY AUTOINCREMENT, -- Unique ID for the identity
    "account_id"       INTEGER NOT NULL,                  -- Associated incoming account ID
    "outgoing_id"      INTEGER NOT NULL,                  -- Associated outgoing server ID
    "email_address"    TEXT NOT NULL UNIQUE,              -- Email address of the identity
    "display_name"     TEXT,                              -- Display name for the identity
    "reply_to"         TEXT,                              -- Optional reply-to address
    "signature"        TEXT,                              -- Email signature
    FOREIGN KEY ("account_id") REFERENCES "incoming_accounts"("account_id") ON DELETE CASCADE,
    FOREIGN KEY ("outgoing_id") REFERENCES "outgoing_servers"("outgoing_id") ON DELETE CASCADE
);

CREATE INDEX "idx_identity_account_id" ON "identities" ("account_id");
CREATE INDEX "idx_identity_outgoing_id" ON "identities" ("outgoing_id");
