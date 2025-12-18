# Multi-Tenant Boilerplate for Laravel

A reusable multi-tenancy boilerplate using [stancl/tenancy](https://tenancyforlaravel.com/) package with database-per-tenant architecture.

## Features

-  ✅ **Database-per-tenant** architecture
-  ✅ **Path-based tenant identification** (`/{tenant-slug}/api/...`)
-  ✅ **User resource syncing** between central and tenant databases
-  ✅ **Laravel Passport** integration for API authentication
-  ✅ **Spatie Permission** for role-based access control
-  ✅ **ULID** for tenant IDs (sortable, collision-resistant)
-  ✅ **Optional Nusawork SSO** integration (commented out by default)

## Requirements

-  PHP 8.2+
-  Laravel 12.x
-  MySQL 8.0+ or PostgreSQL 13+
-  Composer

## Installation

### Quick Install (Recommended)

Use the installer script for automatic setup:

```bash
# Install to existing Laravel project
./install.sh /path/to/your/laravel/project

# Or create a new Laravel project and install
./install.sh --new my-new-project
```

The installer will:

-  ✅ Copy all boilerplate files
-  ✅ Install required composer packages
-  ✅ Add environment variables to `.env`

### Manual Installation

If you prefer manual setup:

```bash
composer require stancl/tenancy:^3.9
composer require laravel/passport:^12.0
composer require spatie/laravel-permission:^6.0
composer require owen-it/laravel-auditing:^14.0
```

### 3. Configure Environment

Add to your `.env`:

```env
# Tenant configuration
TENANT_DB_PREFIX=myapp_
TENANT_CACHE_PREFIX=myapp_
TENANT_STORAGE_PREFIX=myapp_
TENANT_REDIS_PREFIX=myapp_
```

### 4. Register Service Provider

Add to `bootstrap/providers.php`:

```php
return [
    // ...
    App\Providers\TenancyServiceProvider::class,
];
```

### 5. Run Migrations

```bash
# Central migrations
php artisan migrate

# Setup Passport
php artisan passport:install
php artisan passport:client --personal
```

### 6. Configure Spatie Permission

Update `config/permission.php`:

```php
'table_names' => [
    'roles' => 'acl_roles',
    'permissions' => 'acl_permissions',
    'model_has_permissions' => 'acl_model_has_permissions',
    'model_has_roles' => 'acl_model_has_roles',
    'role_has_permissions' => 'acl_role_has_permissions',
],
```

## Directory Structure

```
app/
├── Http/
│   ├── Controllers/Tenant/     # Tenant-specific controllers
│   └── Middleware/
│       └── InitializeTenancyByPathOrId.php
├── Listeners/
│   └── SyncOAuthDataToTenant.php
├── Models/
│   ├── Tenant.php              # Central tenant model
│   ├── TenantUser.php          # Pivot model (user-tenant)
│   ├── User.php                # Central user model
│   └── Tenant/
│       └── User.php            # Tenant user model
├── Providers/
│   └── TenancyServiceProvider.php
├── Services/
│   ├── TenantService.php
│   └── UIDGenerator.php
└── Traits/
    └── Loggable.php

config/
└── tenancy.php

database/
├── migrations/                  # Central migrations
│   ├── create_users_table.php
│   ├── create_tenants_table.php
│   ├── create_domains_table.php
│   └── create_tenant_users_table.php
└── migrations/tenant/           # Tenant migrations
    ├── create_users_table.php
    ├── create_oauth_tables.php
    └── create_permission_tables.php

routes/
├── tenant.php                   # Entry point for tenant routes
├── api-tenant.php               # Tenant API routes
└── web-tenant.php               # Tenant web routes
```

## Usage

### Creating a Tenant

```php
use App\Services\TenantService;

$result = TenantService::store([
    'name' => 'Acme Corp',
    'code' => 'acme',
    // 'slug' => 'acme-corp', // Optional, auto-generated from name
]);

if ($result['status'] === 'success') {
    $tenant = $result['tenant'];
}
```

### Accessing Tenant Context

In tenant routes (after middleware):

```php
// Get current tenant
$tenant = tenant();

// Get tenant ID
$tenantId = tenant()->id;

// Run code in tenant context
tenant()->run(function () {
    // Code runs with tenant database connection
    $users = User::all();
});
```

### API Routes Example

Routes at `/{tenant-slug}/api/...`:

```php
// routes/api-tenant.php
Route::middleware(['auth:api'])->group(function () {
    Route::get('/profile', function () {
        return response()->json([
            'user' => auth()->user(),
            'tenant' => tenant(),
        ]);
    });
});
```

## Customization

### Adding Custom Tenant Columns

1. Create migration to add columns to `tenants` table
2. Update `Tenant::getCustomColumns()` method
3. Update `TenantService` if needed

### Enabling Nusawork SSO Integration

1. Uncomment Nusawork-related code in:

   -  `app/Models/TenantUser.php`
   -  `app/Listeners/SyncOAuthDataToTenant.php`
   -  Migration files

2. Add Nusawork columns to migrations:

   ```php
   $table->string('nusawork_id')->nullable();
   $table->boolean('is_nusawork_integrated')->default(false);
   $table->timestamp('nusawork_integrated_at')->nullable();
   ```

3. Implement SSO token exchange logic

### Adding New Tenant Migrations

Create migrations in `database/migrations/tenant/`:

```bash
php artisan make:migration create_products_table --path=database/migrations/tenant
```

Run tenant migrations:

```bash
php artisan tenants:migrate
```

## Testing

```bash
# Run tests
php artisan test

# Run tenant-specific tests
php artisan test --filter=TenantTest
```

## License

MIT License
