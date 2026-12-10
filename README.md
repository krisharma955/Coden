# Coden

Coden is a code snippet library and reusable bundle platform. It lets users publish and organise code snippets, save snippets into personal folders, star useful snippets, and retrieve curated bundles of files. Administrators manage the snippet review process and maintain downloadable bundles.

The backend is implemented with Spring Boot and PostgreSQL. Uploaded bundle files are stored in object storage through the MinIO client, while bundle metadata and application data are stored in the relational database.

## Architecture

The diagram below shows the main application areas and their relationships: identity and security, bundles and object storage, snippets and organisation, and shared platform services.

![Coden application architecture](docs/architecture.png)

## Features

### Authentication and user accounts

- Email and password signup and login.
- JWT access tokens for authenticated API requests.
- BCrypt password hashing.
- GitHub OAuth2 login.
- A current-user endpoint for retrieving the authenticated user's profile.
- User roles: `USER`, `ADMIN`, and `SUPER_ADMIN`.
- Bootstrap creation of a super-admin account when enabled in configuration.

For bearer-token authentication, include the access token in the request header:

```http
Authorization: Bearer <access-token>
```

### Snippet library

Users can create and manage code snippets containing a title, description, source code, language, optional framework, and snippet type.

Each snippet has a review status:

- `PENDING`
- `APPROVED`
- `REJECTED`

The snippet listing supports filtering by language, framework, snippet type, and review status, as well as text search and pagination. Snippets can be retrieved by ID, updated, reviewed, and deleted.

Non-approved snippets are not exposed to ordinary users. The creator and users with administrative roles can access them for review and management.

The language and snippet-type values are represented by enums in the backend. Supported languages include Java, JavaScript, TypeScript, Python, C, C++, C#, Go, Rust, Kotlin, Swift, PHP, Ruby, Dart, R, Scala, HTML, CSS, SQL, Shell, and Bash. Snippet types cover categories such as authentication, authorization, databases, APIs, validation, security, file handling, error handling, concurrency, algorithms, configuration, testing, storage, WebSockets, frontend components, AI, and utilities.

### Folders

Users can create personal folders with a name and optional description.

- List folders with search and pagination.
- Retrieve a folder by ID.
- Update folder details.
- Delete a folder.
- Add snippets to a folder.
- List a folder's snippets with pagination.
- Remove a snippet from a folder.

Folder operations are scoped to the authenticated user. A user cannot access or modify another user's folders.

### Starred snippets

Users can star snippets and maintain a separate list of starred items.

- Star a snippet.
- List starred snippets with optional search and pagination.
- Remove a star.

A user cannot create duplicate stars for the same snippet.

### Bundles

Bundles are curated collections of files managed by administrators.

A bundle contains a name, description, category, status, and creator. The supported categories are:

- `AUTHENTICATION`
- `DATABASE`
- `SECURITY`
- `DEVOPS`
- `API`
- `UI`
- `UTILITIES`
- `OTHER`

Bundle status is represented by:

- `DRAFT`
- `PUBLISHED`
- `ARCHIVED`

Administrators can create, update, retrieve, search, filter, and delete bundles. The bundle listing supports category filtering and pagination.

Published bundles are visible to regular users. Draft and archived bundles are restricted to administrators.

### Bundle files and object storage

Administrators can upload files into a bundle using a multipart request. Each file record stores its bundle association, logical file path, file name, extension, size, language, object key, and uploader.

The actual file contents are stored in the configured MinIO-compatible object store. The database stores the metadata and object key used to locate each stored file.

Bundle file operations include:

- Upload a file to a bundle.
- List a bundle's files.
- Retrieve a file's metadata.
- Update file metadata such as its path, name, extension, or language.
- Delete a file.

File paths are validated before storage. Duplicate paths within the same bundle are rejected. File modification is restricted to the uploader or a super-admin.

### Bundle downloads

The bundle download endpoint streams the files from object storage into a ZIP archive. The stored logical file paths are used as ZIP entry paths, preserving the directory structure selected when files were uploaded.

Only authenticated users can download a bundle. Regular users can download published bundles; administrators can also access non-published bundles.

### Notifications

Coden stores notifications in PostgreSQL and exposes APIs for users to manage their own notification inbox.

The notification API supports:

- Listing notifications with pagination and read-state filtering.
- Retrieving a notification by ID.
- Retrieving the unread notification count.
- Marking one notification as read.
- Marking all notifications as read.

Notifications are generated by application events involving snippets and bundles. For example, snippet creation can notify admins or super-admins, while bundle and bundle-file changes can notify super-admins. Notification records include a type, message, reference ID, actor, recipient, and read state.

### Administrative access and role management

The application has three roles:

| Role | Responsibility |
| --- | --- |
| `USER` | Create and manage personal snippets, folders, stars, and access published content |
| `ADMIN` | Review snippets and manage bundles and bundle files |
| `SUPER_ADMIN` | Manage user roles and perform elevated administrative operations |

A super-admin can look up a user by email and change a user's role by user ID or email. The service prevents promoting another account to `SUPER_ADMIN` through these role-update operations.

## Technology stack

| Area | Technology |
| --- | --- |
| Language | Java 21 |
| Backend framework | Spring Boot 4.1.1 |
| Build | Maven |
| API | Spring MVC |
| Persistence | Spring Data JPA and Hibernate |
| Database | PostgreSQL |
| Schema migrations | Flyway |
| Authentication and authorization | Spring Security, JWT, BCrypt |
| Social login | Spring Security OAuth2 Client with GitHub |
| Object storage | MinIO Java SDK |
| Object-storage HTTP client | OkHttp |
| DTO mapping | MapStruct |
| Boilerplate reduction | Lombok |
| Request validation | Jakarta Bean Validation |
| Containerization | Docker |

## Project structure

The backend source is organised under `src/main/java/com/k955/Coden`.

| Package | Responsibility |
| --- | --- |
| `controller` | REST controllers for authentication, snippets, folders, bundles, bundle files, stars, notifications, super-admin operations, and health checks |
| `service` | Service interfaces |
| `service/impl` | Business logic for application features |
| `entity` | JPA entities |
| `repository` | Spring Data repositories |
| `dtos` | API request and response models |
| `enums` | Roles, snippet metadata, bundle metadata, languages, and notification types |
| `security` | JWT authentication, user-details loading, Spring Security configuration, and OAuth2 handling |
| `config` | CORS and MinIO client configuration |
| `mapper` | MapStruct mappers |
| `specification` | Dynamic database filters for list endpoints |
| `bootstrap` | Startup creation of the configured super-admin |
| `exception` | Application exceptions and centralized exception handling |

Flyway SQL migrations are located in `src/main/resources/db/migration`.

## API reference

The backend exposes the following REST endpoints. Unless noted as public, requests require a valid JWT access token. The role restrictions below describe the checks implemented by the services and security configuration.

### Authentication

| Method | Endpoint | Description | Access |
| --- | --- | --- | --- |
| `POST` | `/api/auth/signup` | Register an account | Public |
| `POST` | `/api/auth/login` | Authenticate using email and password | Public |
| `GET` | `/api/auth/me` | Get the current user's profile | Authenticated |
| `GET` | `/oauth2/authorization/github` | Start GitHub OAuth2 login | Public |

Signup request:

```http
POST /api/auth/signup
Content-Type: application/json
```

```json
{
  "name": "Alex Morgan",
  "username": "alexmorgan",
  "email": "alex@example.com",
  "password": "your-password"
}
```

Login request:

```http
POST /api/auth/login
Content-Type: application/json
```

```json
{
  "email": "alex@example.com",
  "password": "your-password"
}
```

The signup and login endpoints return an authentication response containing an access token and the user's profile.

### Snippets

| Method | Endpoint | Description | Access |
| --- | --- | --- | --- |
| `POST` | `/api/snippets` | Create a snippet | Authenticated |
| `GET` | `/api/snippets` | List snippets with filters and pagination | Public for visible snippets |
| `GET` | `/api/snippets/{snippetId}` | Retrieve a snippet | Public for approved snippets; creator/admin access for non-approved snippets |
| `PATCH` | `/api/snippets/{snippetId}` | Update a snippet | Creator, admin, or super-admin |
| `PATCH` | `/api/snippets/review/{snippetId}` | Change snippet review status | Administrative review |
| `DELETE` | `/api/snippets/{snippetId}` | Delete a snippet | Creator or administrative access |

Create-snippet request:

```http
POST /api/snippets
Authorization: Bearer <access-token>
Content-Type: application/json
```

```json
{
  "title": "JWT validation filter",
  "description": "A Spring Security request filter for validating bearer tokens.",
  "code": "/* snippet source code */",
  "language": "JAVA",
  "framework": "SPRING_BOOT",
  "snippetType": "SECURITY"
}
```

`framework` is optional. `language` and `snippetType` must use values defined by the backend enums.

Snippet listing filters:

| Query parameter | Description |
| --- | --- |
| `language` | Filter by language |
| `framework` | Filter by framework |
| `snippetType` | Filter by snippet type |
| `snippetStatus` | Filter by review status |
| `search` | Text search |
| `page` | Zero-based page index |
| `size` | Page size |
| `sort` | Spring Data sort expression |

The default page size is 5, sorted by `updatedAt` descending.

### Folders

| Method | Endpoint | Description |
| --- | --- | --- |
| `POST` | `/api/folders` | Create a folder |
| `GET` | `/api/folders` | List the current user's folders |
| `GET` | `/api/folders/{folderId}` | Retrieve a folder |
| `PATCH` | `/api/folders/{folderId}` | Update a folder |
| `DELETE` | `/api/folders/{folderId}` | Delete a folder |
| `POST` | `/api/folders/{folderId}/snippets/{snippetId}` | Add a snippet to a folder |
| `GET` | `/api/folders/{folderId}/snippets` | List snippets in a folder |
| `DELETE` | `/api/folders/{folderId}/snippets/{snippetId}` | Remove a snippet from a folder |

Create-folder request:

```json
{
  "name": "Spring Security",
  "description": "Authentication and authorization snippets"
}
```

The folder listing accepts `search`, `page`, `size`, and `sort`. The default page size is 5, sorted by `createdAt` descending. Folder and folder-item access is scoped to the authenticated user.

### Starred snippets

| Method | Endpoint | Description |
| --- | --- | --- |
| `POST` | `/api/stars/{snippetId}` | Star a snippet |
| `GET` | `/api/stars` | List the current user's starred snippets |
| `DELETE` | `/api/stars/{snippetId}` | Remove a star |

The listing accepts `search`, `page`, `size`, and `sort`. Its default page size is 5, sorted by `starredAt` descending.

### Bundles

| Method | Endpoint | Description | Access |
| --- | --- | --- | --- |
| `POST` | `/api/bundles` | Create a bundle | Admin or super-admin |
| `GET` | `/api/bundles` | List bundles | Public for published bundles; administrators can see drafts and archived bundles |
| `GET` | `/api/bundles/{bundleId}` | Retrieve a bundle | Same visibility rules as listing |
| `PATCH` | `/api/bundles/{bundleId}` | Update a bundle | Creator-admin or super-admin |
| `DELETE` | `/api/bundles/{bundleId}` | Delete a bundle | Creator-admin or super-admin |
| `GET` | `/api/bundles/{bundleId}/download` | Download bundle as ZIP | Authenticated; visibility rules apply |

Create-bundle request:

```json
{
  "name": "Spring Boot Authentication",
  "description": "Reusable authentication-related files.",
  "bundleStatus": "DRAFT",
  "bundleCategory": "AUTHENTICATION"
}
```

The bundle listing accepts `bundleCategory`, `search`, `page`, `size`, and `sort`. The default page size is 5, sorted by `updatedAt` descending.

### Bundle files

Bundle-file routes share the `/api/bundles` base path.

| Method | Endpoint | Description | Access |
| --- | --- | --- | --- |
| `POST` | `/api/bundles/{bundleId}/files` | Upload a file | Admin or super-admin |
| `GET` | `/api/bundles/{bundleId}/files` | List file metadata | Bundle visibility rules apply |
| `GET` | `/api/bundles/{bundleId}/files/{fileId}` | Retrieve file metadata | Bundle visibility rules apply |
| `PATCH` | `/api/bundles/{bundleId}/files/{fileId}` | Update file metadata | Uploader or super-admin |
| `DELETE` | `/api/bundles/{bundleId}/files/{fileId}` | Delete a file | Uploader or super-admin |

The upload endpoint consumes `multipart/form-data` with the following parts and parameters:

| Name | Type | Description |
| --- | --- | --- |
| `file` | Multipart file | File contents |
| `filePath` | String query parameter | Relative path to use inside the bundle |
| `language` | Enum query parameter | Language associated with the file |

Example:

```bash
curl -X POST \
  "http://localhost:8080/api/bundles/<bundle-id>/files?filePath=src/main/java/App.java&language=JAVA" \
  -H "Authorization: Bearer <access-token>" \
  -F "file=@App.java"
```

The configured multipart defaults are a maximum file size of 1 MB and a maximum request size of 2 MB. These can be changed using `MAX_FILE_SIZE` and `MAX_REQUEST_SIZE`.

### Notifications

| Method | Endpoint | Description |
| --- | --- | --- |
| `GET` | `/api/notifications` | List the current user's notifications |
| `GET` | `/api/notifications/{notificationId}` | Retrieve a notification |
| `GET` | `/api/notifications/unread-count` | Get unread notification count |
| `PATCH` | `/api/notifications/{notificationId}/read` | Mark one notification as read |
| `PATCH` | `/api/notifications/read-all` | Mark all notifications as read |

The listing accepts `isRead`, `page`, `size`, and `sort`. The default page size is 5, sorted by `updatedAt` descending. Notification records are scoped to the authenticated user.

### Super-admin operations

| Method | Endpoint | Description | Access |
| --- | --- | --- | --- |
| `GET` | `/api/sup-adm/user?email={email}` | Find a user by email | Super-admin |
| `PATCH` | `/api/sup-adm/by-email?email={email}` | Update a user's role by email | Super-admin |
| `PATCH` | `/api/sup-adm/{userId}` | Update a user's role by ID | Super-admin |

Role-update request:

```json
{
  "role": "ADMIN"
}
```

The role value must be one of `USER` or `ADMIN` for these update operations. The service rejects assigning `SUPER_ADMIN` through this API.

### Health

| Method | Endpoint | Description | Access |
| --- | --- | --- | --- |
| `GET` | `/health-check` | Basic application health response | Public |
| `GET` | `/actuator/health` | Spring Boot Actuator health endpoint | Public |

## Configuration

Application configuration is read from environment variables. The following variables are referenced by `application.yaml`.

### PostgreSQL

| Variable | Description |
| --- | --- |
| `DB_URL` | PostgreSQL JDBC URL |
| `DB_USERNAME` | Database username |
| `DB_PASSWORD` | Database password |

### JWT

| Variable | Description |
| --- | --- |
| `JWT_SECRET_KEY` | Signing key used to issue and validate JWTs |
| `JWT_EXPIRATION` | Access-token lifetime in milliseconds |

### GitHub OAuth2

| Variable | Description |
| --- | --- |
| `GITHUB_CLIENT_ID` | GitHub OAuth application client ID |
| `GITHUB_CLIENT_SECRET` | GitHub OAuth application client secret |
| `APP_OAUTH_REDIRECT_BASE` | Frontend base URL used by the OAuth success and failure handlers |

The backend configures the GitHub OAuth2 callback through Spring Security's default OAuth2 client flow. The frontend redirect base is used after authentication.

### MinIO object storage

| Variable | Description |
| --- | --- |
| `MINIO_URL` | MinIO endpoint URL |
| `MINIO_ACCESS_KEY` | MinIO access key |
| `MINIO_SECRET_KEY` | MinIO secret key |
| `MINIO_BUCKET` | Bucket used for bundle files |
| `MINIO_REGION` | MinIO region; defaults to `us-east-1` in the client configuration |

The storage service checks for the configured bucket during startup and before uploads. It creates the bucket when it does not exist and the MinIO endpoint is reachable.

### Application and server

| Variable | Description |
| --- | --- |
| `APP_CORS_ALLOWED_ORIGINS` | Comma-separated list of allowed frontend origins |
| `SUPER_ADMIN_ENABLED` | Enables the super-admin bootstrap; defaults to `true` |
| `SUPER_ADMIN_NAME` | Bootstrap super-admin name |
| `SUPER_ADMIN_USERNAME` | Bootstrap super-admin username |
| `SUPER_ADMIN_EMAIL` | Bootstrap super-admin email |
| `SUPER_ADMIN_PASSWORD` | Bootstrap super-admin password |
| `MAX_FILE_SIZE` | Maximum size of an uploaded file; defaults to `1MB` |
| `MAX_REQUEST_SIZE` | Maximum multipart request size; defaults to `2MB` |
| `PORT` | HTTP server port; defaults to `8080` |

Example local environment:

```env
DB_URL=jdbc:postgresql://localhost:5432/coden
DB_USERNAME=postgres
DB_PASSWORD=change-me

JWT_SECRET_KEY=replace-with-a-secure-signing-key
JWT_EXPIRATION=86400000

GITHUB_CLIENT_ID=your-github-oauth-client-id
GITHUB_CLIENT_SECRET=your-github-oauth-client-secret
APP_OAUTH_REDIRECT_BASE=http://localhost:3000

MINIO_URL=http://localhost:9000
MINIO_ACCESS_KEY=minioadmin
MINIO_SECRET_KEY=minioadmin
MINIO_BUCKET=coden
MINIO_REGION=us-east-1

APP_CORS_ALLOWED_ORIGINS=http://localhost:3000

SUPER_ADMIN_ENABLED=true
SUPER_ADMIN_NAME=Coden Super Admin
SUPER_ADMIN_USERNAME=coden-admin
SUPER_ADMIN_EMAIL=admin@example.com
SUPER_ADMIN_PASSWORD=change-me

MAX_FILE_SIZE=1MB
MAX_REQUEST_SIZE=2MB
PORT=8080
```

Use your own credentials and keep actual secrets out of version control. The bootstrap super-admin is created only when `SUPER_ADMIN_ENABLED` is `true` and the configured email does not already exist.

## Running locally

### Requirements

- Java 21
- PostgreSQL
- Maven 3.9+ or the included Maven wrapper
- A reachable MinIO-compatible object storage endpoint
- GitHub OAuth application credentials to use GitHub login

### 1. Clone the repository

```bash
git clone https://github.com/krisharma955/Coden.git
cd Coden
```

### 2. Create the PostgreSQL database

For example:

```sql
CREATE DATABASE coden;
```

Configure `DB_URL`, `DB_USERNAME`, and `DB_PASSWORD` for the database.

### 3. Start MinIO

Provide a MinIO server and create or configure the bucket named by `MINIO_BUCKET`. The application's storage service also attempts to create the bucket if it does not exist and the storage service is reachable.

Set `MINIO_URL`, `MINIO_ACCESS_KEY`, `MINIO_SECRET_KEY`, `MINIO_BUCKET`, and `MINIO_REGION`.

### 4. Configure environment variables

Set the variables listed in the Configuration section in your shell or IDE run configuration. GitHub OAuth credentials are required for the OAuth login flow.

### 5. Run the application

macOS or Linux:

```bash
./mvnw spring-boot:run
```

Windows:

```bat
mvnw.cmd spring-boot:run
```

Flyway applies the migrations in `src/main/resources/db/migration` during startup. Hibernate is configured with `ddl-auto: validate`, so the application validates the schema rather than generating or updating it.

The server listens on port `8080` by default, unless `PORT` is configured.

## Running with Docker

The repository includes a multi-stage Dockerfile. It builds the application with Maven and Java 21, then runs the packaged JAR on a Java 21 JRE image as a non-root user.

Build the image:

```bash
docker build -t coden .
```

Run the container with the required configuration:

```bash
docker run --rm -p 8080:8080 \
  -e DB_URL="jdbc:postgresql://host.docker.internal:5432/coden" \
  -e DB_USERNAME="postgres" \
  -e DB_PASSWORD="change-me" \
  -e JWT_SECRET_KEY="replace-with-a-secure-signing-key" \
  -e JWT_EXPIRATION="86400000" \
  -e GITHUB_CLIENT_ID="your-github-oauth-client-id" \
  -e GITHUB_CLIENT_SECRET="your-github-oauth-client-secret" \
  -e APP_OAUTH_REDIRECT_BASE="http://localhost:3000" \
  -e MINIO_URL="http://host.docker.internal:9000" \
  -e MINIO_ACCESS_KEY="minioadmin" \
  -e MINIO_SECRET_KEY="minioadmin" \
  -e MINIO_BUCKET="coden" \
  -e MINIO_REGION="us-east-1" \
  -e APP_CORS_ALLOWED_ORIGINS="http://localhost:3000" \
  -e SUPER_ADMIN_ENABLED="true" \
  -e SUPER_ADMIN_NAME="Coden Super Admin" \
  -e SUPER_ADMIN_USERNAME="coden-admin" \
  -e SUPER_ADMIN_EMAIL="admin@example.com" \
  -e SUPER_ADMIN_PASSWORD="change-me" \
  coden
```

The PostgreSQL and MinIO hostnames in the example use `host.docker.internal`. Change them to addresses reachable from the container in your environment. The database and object store are separate services and must be available to the application.

## Database migrations

Flyway migration files are stored in `src/main/resources/db/migration` and are applied in version order.

The current migration set creates and evolves the schema for:

- Users and snippets.
- Snippet review status.
- Folders.
- Starred snippets.
- Folder-to-snippet associations.
- Bundles and bundle files.
- Notifications.
- GitHub OAuth-related user fields.

## Tests

Run the Maven test phase with:

```bash
./mvnw test
```

The current test source contains the Spring Boot application test class under `src/test/java`.

## Notes

- Coden stores snippet code and metadata in PostgreSQL. Bundle file contents are stored in MinIO object storage.
- Bundle downloads are assembled as ZIP streams by the backend; the application does not need to persist a generated ZIP archive.
- Snippet visibility depends on review status and the caller's role.
- Bundle visibility depends on publication status and the caller's role.
- GitHub OAuth is implemented through Spring Security OAuth2 Client. The application also supports email/password authentication with JWTs.
