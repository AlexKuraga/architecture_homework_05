```sql
-- =========================================================
-- File Storage API
-- queries.sql
--
-- SQL queries used by the REST API application.
-- Database: PostgreSQL
-- =========================================================



-- =========================================================
-- USERS
-- =========================================================



-- ---------------------------------------------------------
-- Endpoint:
-- POST /users
--
-- Description:
-- Create a new user account.
-- ---------------------------------------------------------

INSERT INTO users (
    login,
    password_salt,
    password_hash,
    first_name,
    last_name
)
VALUES (
    $1,
    $2,
    $3,
    $4,
    $5
)
RETURNING
    id::text,
    login,
    password_salt,
    password_hash,
    first_name,
    last_name,
    created_at::text;



-- ---------------------------------------------------------
-- Internal query:
-- Find user by login.
--
-- Used for:
-- - authentication
-- - duplicate login check
-- ---------------------------------------------------------

SELECT
    id::text,
    login,
    password_salt,
    password_hash,
    first_name,
    last_name,
    created_at::text
FROM users
WHERE login = $1;



-- ---------------------------------------------------------
-- Endpoint:
-- GET /users?login={login}
--
-- Description:
-- Search user by exact login.
-- ---------------------------------------------------------

SELECT
    id::text,
    login,
    password_salt,
    password_hash,
    first_name,
    last_name,
    created_at::text
FROM users
WHERE login = $1
ORDER BY login ASC;



-- ---------------------------------------------------------
-- Endpoint:
-- GET /users?firstNameMask={mask}
--
-- Description:
-- Search users by first name mask.
-- Supports:
-- - * wildcard
-- - case-insensitive search
-- ---------------------------------------------------------

SELECT
    id::text,
    login,
    password_salt,
    password_hash,
    first_name,
    last_name,
    created_at::text
FROM users
WHERE LOWER(first_name)
LIKE LOWER($1) ESCAPE '\'
ORDER BY login ASC;



-- ---------------------------------------------------------
-- Endpoint:
-- GET /users?lastNameMask={mask}
--
-- Description:
-- Search users by last name mask.
-- Supports:
-- - * wildcard
-- - case-insensitive search
-- ---------------------------------------------------------

SELECT
    id::text,
    login,
    password_salt,
    password_hash,
    first_name,
    last_name,
    created_at::text
FROM users
WHERE LOWER(last_name)
LIKE LOWER($1) ESCAPE '\'
ORDER BY login ASC;



-- ---------------------------------------------------------
-- Endpoint:
-- GET /users
--
-- Description:
-- Combined search with multiple filters.
-- ---------------------------------------------------------

SELECT
    id::text,
    login,
    password_salt,
    password_hash,
    first_name,
    last_name,
    created_at::text
FROM users
WHERE 1 = 1
    AND (
        $1 IS NULL
        OR login = $1
    )
    AND (
        $2 IS NULL
        OR LOWER(first_name)
           LIKE LOWER($2) ESCAPE '\'
    )
    AND (
        $3 IS NULL
        OR LOWER(last_name)
           LIKE LOWER($3) ESCAPE '\'
    )
ORDER BY login ASC;



-- =========================================================
-- AUTHENTICATION / SESSIONS
-- =========================================================



-- ---------------------------------------------------------
-- Endpoint:
-- POST /auth/login
--
-- Description:
-- Verify user credentials.
-- ---------------------------------------------------------

SELECT
    id::text,
    login,
    password_salt,
    password_hash,
    first_name,
    last_name,
    created_at::text
FROM users
WHERE login = $1;



-- ---------------------------------------------------------
-- Internal query:
-- Create access token session.
-- ---------------------------------------------------------

INSERT INTO sessions (
    token,
    user_id
)
VALUES (
    $1,
    $2
);



-- ---------------------------------------------------------
-- Internal query:
-- Validate bearer token.
-- ---------------------------------------------------------

SELECT
    user_id::text
FROM sessions
WHERE token = $1;



-- =========================================================
-- FOLDERS
-- =========================================================



-- ---------------------------------------------------------
-- Endpoint:
-- POST /folders
--
-- Description:
-- Check parent folder existence.
-- ---------------------------------------------------------

SELECT COUNT(*)
FROM folders
WHERE id = $1
  AND owner_user_id = $2;



-- ---------------------------------------------------------
-- Endpoint:
-- POST /folders
--
-- Description:
-- Create new folder.
-- ---------------------------------------------------------

INSERT INTO folders (
    name,
    parent_folder_id,
    owner_user_id
)
VALUES (
    $1,
    $2,
    $3
)
RETURNING
    id::text,
    name,
    parent_folder_id::text,
    owner_user_id::text,
    created_at::text;



-- ---------------------------------------------------------
-- Endpoint:
-- GET /folders
--
-- Description:
-- Get all folders belonging to current user.
-- ---------------------------------------------------------

SELECT
    id::text,
    name,
    parent_folder_id::text,
    owner_user_id::text,
    created_at::text
FROM folders
WHERE owner_user_id = $1
ORDER BY name;



-- ---------------------------------------------------------
-- Endpoint:
-- DELETE /folders/{folderId}
--
-- Description:
-- Delete folder by identifier.
-- Folder must be empty.
-- ---------------------------------------------------------

DELETE FROM folders
WHERE id = $1
  AND owner_user_id = $2;



-- =========================================================
-- FILES
-- =========================================================



-- ---------------------------------------------------------
-- Endpoint:
-- POST /folders/{folderId}/files
--
-- Description:
-- Check folder existence and ownership.
-- ---------------------------------------------------------

SELECT COUNT(*)
FROM folders
WHERE id = $1
  AND owner_user_id = $2;



-- ---------------------------------------------------------
-- Endpoint:
-- POST /folders/{folderId}/files
--
-- Description:
-- Create new file inside folder.
-- ---------------------------------------------------------

INSERT INTO files (
    folder_id,
    name,
    media_type,
    content_base64,
    size_bytes
)
VALUES (
    $1,
    $2,
    $3,
    $4,
    $5
)
RETURNING
    id::text,
    folder_id::text,
    name,
    media_type,
    content_base64,
    size_bytes,
    created_at::text;



-- ---------------------------------------------------------
-- Endpoint:
-- GET /folders/{folderId}/files/{fileName}
--
-- Description:
-- Get file by folder and file name.
-- ---------------------------------------------------------

SELECT
    f.id::text,
    f.folder_id::text,
    f.name,
    f.media_type,
    f.content_base64,
    f.size_bytes,
    f.created_at::text
FROM files f
JOIN folders fo
    ON fo.id = f.folder_id
WHERE f.folder_id = $1
  AND f.name = $2
  AND fo.owner_user_id = $3;



-- ---------------------------------------------------------
-- Endpoint:
-- GET /files?name={fileName}
--
-- Description:
-- Search files by exact file name.
-- Returns only files belonging to current user.
-- ---------------------------------------------------------

SELECT
    f.id::text,
    f.folder_id::text,
    f.name,
    f.media_type,
    f.content_base64,
    f.size_bytes,
    f.created_at::text
FROM files f
JOIN folders fo
    ON fo.id = f.folder_id
WHERE fo.owner_user_id = $1
  AND f.name = $2
ORDER BY f.created_at DESC;



-- ---------------------------------------------------------
-- Endpoint:
-- DELETE /folders/{folderId}/files/{fileName}
--
-- Description:
-- Delete file from folder.
-- ---------------------------------------------------------

DELETE FROM files f
USING folders fo
WHERE f.folder_id = fo.id
  AND fo.owner_user_id = $1
  AND f.folder_id = $2
  AND f.name = $3;



-- =========================================================
-- INDEX VALIDATION QUERIES
-- =========================================================



-- ---------------------------------------------------------
-- Query:
-- Search user by first name prefix.
--
-- Uses index:
-- idx_users_first_name_prefix
-- ---------------------------------------------------------

SELECT *
FROM users
WHERE LOWER(first_name)
LIKE LOWER('ali%');



-- ---------------------------------------------------------
-- Query:
-- Search user by last name prefix.
--
-- Uses index:
-- idx_users_last_name_prefix
-- ---------------------------------------------------------

SELECT *
FROM users
WHERE LOWER(last_name)
LIKE LOWER('pet%');



-- ---------------------------------------------------------
-- Query:
-- Get folders for user.
--
-- Uses index:
-- idx_folders_owner
-- ---------------------------------------------------------

SELECT *
FROM folders
WHERE owner_user_id = $1;



-- ---------------------------------------------------------
-- Query:
-- Find child folders.
--
-- Uses index:
-- idx_folders_parent
-- ---------------------------------------------------------

SELECT *
FROM folders
WHERE parent_folder_id = $1;



-- ---------------------------------------------------------
-- Query:
-- Find file by folder and name.
--
-- Uses index:
-- idx_files_folder_name
-- ---------------------------------------------------------

SELECT *
FROM files
WHERE folder_id = $1
  AND name = $2;



-- ---------------------------------------------------------
-- Query:
-- Get all files in folder.
--
-- Uses index:
-- idx_files_folder
-- ---------------------------------------------------------

SELECT *
FROM files
WHERE folder_id = $1;
```
