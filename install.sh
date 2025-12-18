#!/bin/bash

# Multi-Tenant Boilerplate Installer
# Usage: ./install.sh /path/to/project [--with-nusawork]

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Get script directory (where boilerplate files are)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Parse arguments
WITH_NUSAWORK=false
TARGET_PATH=""

for arg in "$@"; do
    case $arg in
        --with-nusawork)
            WITH_NUSAWORK=true
            shift
            ;;
        *)
            if [ -z "$TARGET_PATH" ]; then
                TARGET_PATH="$arg"
            fi
            ;;
    esac
done

echo -e "${BLUE}╔════════════════════════════════════════════╗${NC}"
echo -e "${BLUE}║   Multi-Tenant Boilerplate Installer       ║${NC}"
echo -e "${BLUE}╚════════════════════════════════════════════╝${NC}"
echo ""

if $WITH_NUSAWORK; then
    echo -e "${GREEN}Nusawork SSO Integration: ENABLED${NC}"
else
    echo -e "${YELLOW}Nusawork SSO Integration: Disabled (use --with-nusawork to enable)${NC}"
fi
echo ""

# Check if target directory is provided
if [ -z "$TARGET_PATH" ]; then
    echo -e "${YELLOW}Usage: ./install.sh /path/to/project [--with-nusawork]${NC}"
    echo ""
    echo "Options:"
    echo "  --with-nusawork    Enable Nusawork SSO integration"
    echo ""
    echo "This script will:"
    echo "  1. Create a new Laravel project (if directory doesn't exist)"
    echo "  2. Copy all boilerplate files"
    echo "  3. Install required packages"
    echo "  4. Configure environment"
    echo "  5. Run migrations"
    echo "  6. Setup Laravel Passport"
    echo ""
    echo -e "${GREEN}After completion, just run: php artisan serve${NC}"
    exit 1
fi

TARGET_DIR="$TARGET_PATH"

# Expand ~ to home directory
TARGET_DIR="${TARGET_DIR/#\~/$HOME}"

# Get project name from path
PROJECT_NAME=$(basename "$TARGET_DIR")
PARENT_DIR=$(dirname "$TARGET_DIR")

# Create parent directory if not exists
if [ ! -d "$PARENT_DIR" ]; then
    echo -e "${YELLOW}Creating parent directory: $PARENT_DIR${NC}"
    mkdir -p "$PARENT_DIR"
fi

# If directory doesn't exist OR is not a Laravel project, create new Laravel project
if [ ! -d "$TARGET_DIR" ] || [ ! -f "$TARGET_DIR/artisan" ]; then
    echo -e "${GREEN}Creating new Laravel project: $PROJECT_NAME${NC}"
    
    # Remove directory if exists but not a Laravel project
    if [ -d "$TARGET_DIR" ]; then
        rm -rf "$TARGET_DIR"
    fi
    
    cd "$PARENT_DIR"
    composer create-project laravel/laravel "$PROJECT_NAME"
    echo ""
fi

echo -e "${GREEN}Installing Multi-Tenant Boilerplate...${NC}"
echo "Source: $SCRIPT_DIR"
echo "Target: $TARGET_DIR"
echo ""

# Create necessary directories
echo -e "${YELLOW}[1/8] Creating directories...${NC}"
mkdir -p "$TARGET_DIR/app/Http/Middleware"
mkdir -p "$TARGET_DIR/app/Http/Controllers/Auth"
mkdir -p "$TARGET_DIR/app/Http/Controllers/Tenant"
mkdir -p "$TARGET_DIR/app/Models/Tenant"
mkdir -p "$TARGET_DIR/app/Providers"
mkdir -p "$TARGET_DIR/app/Services/Tenant"
mkdir -p "$TARGET_DIR/app/Jobs"
mkdir -p "$TARGET_DIR/app/Listeners"
mkdir -p "$TARGET_DIR/app/Traits"
mkdir -p "$TARGET_DIR/database/migrations/tenant"
mkdir -p "$TARGET_DIR/database/seeders"

# Copy files
echo -e "${YELLOW}[2/8] Copying boilerplate files...${NC}"

# App files - Core
cp "$SCRIPT_DIR/app/Http/Middleware/InitializeTenancyByPathOrId.php" "$TARGET_DIR/app/Http/Middleware/"
cp "$SCRIPT_DIR/app/Models/Tenant.php" "$TARGET_DIR/app/Models/"
cp "$SCRIPT_DIR/app/Models/TenantUser.php" "$TARGET_DIR/app/Models/"
cp "$SCRIPT_DIR/app/Models/User.php" "$TARGET_DIR/app/Models/"
cp "$SCRIPT_DIR/app/Models/Tenant/User.php" "$TARGET_DIR/app/Models/Tenant/"
cp "$SCRIPT_DIR/app/Providers/TenancyServiceProvider.php" "$TARGET_DIR/app/Providers/"
cp "$SCRIPT_DIR/app/Services/TenantService.php" "$TARGET_DIR/app/Services/"
cp "$SCRIPT_DIR/app/Services/UIDGenerator.php" "$TARGET_DIR/app/Services/"
cp "$SCRIPT_DIR/app/Listeners/SyncOAuthDataToTenant.php" "$TARGET_DIR/app/Listeners/"
cp "$SCRIPT_DIR/app/Traits/Loggable.php" "$TARGET_DIR/app/Traits/"

# App files - Nusawork (always copy, enabled by flag)
cp "$SCRIPT_DIR/app/Services/NusaworkLoginService.php" "$TARGET_DIR/app/Services/"
cp "$SCRIPT_DIR/app/Services/Tenant/NusaworkIntegrationService.php" "$TARGET_DIR/app/Services/Tenant/"
cp "$SCRIPT_DIR/app/Jobs/SyncNusaworkMasterData.php" "$TARGET_DIR/app/Jobs/"
cp "$SCRIPT_DIR/app/Http/Controllers/Auth/NusaworkCallbackController.php" "$TARGET_DIR/app/Http/Controllers/Auth/"
cp "$SCRIPT_DIR/app/Http/Controllers/Tenant/NusaworkController.php" "$TARGET_DIR/app/Http/Controllers/Tenant/"

# Config
cp "$SCRIPT_DIR/config/tenancy.php" "$TARGET_DIR/config/"

# Migrations
cp "$SCRIPT_DIR/database/migrations/"*.php "$TARGET_DIR/database/migrations/"
cp "$SCRIPT_DIR/database/migrations/tenant/"*.php "$TARGET_DIR/database/migrations/tenant/"

# Seeders
cp "$SCRIPT_DIR/database/seeders/TenantDatabaseSeeder.php" "$TARGET_DIR/database/seeders/"

# Routes
cp "$SCRIPT_DIR/routes/tenant.php" "$TARGET_DIR/routes/"
cp "$SCRIPT_DIR/routes/api-tenant.php" "$TARGET_DIR/routes/"
cp "$SCRIPT_DIR/routes/web-tenant.php" "$TARGET_DIR/routes/"

echo -e "${GREEN}   ✓ Files copied${NC}"

# Enable Nusawork SSO if flag is set
if $WITH_NUSAWORK; then
    echo -e "${YELLOW}[3/8] Enabling Nusawork SSO integration...${NC}"
    
    # Uncomment Nusawork code in migrations using simple sed patterns
    # Central tenant_users migration
    TENANT_USERS_MIGRATION="$TARGET_DIR/database/migrations/0001_01_01_000003_create_tenant_users_table.php"
    if [ -f "$TENANT_USERS_MIGRATION" ]; then
        sed -i.bak "s|// \$table->string('nusawork_id|\$table->string('nusawork_id|g" "$TENANT_USERS_MIGRATION"
        sed -i.bak "s|// \$table->boolean('is_nusawork_integrated|\$table->boolean('is_nusawork_integrated|g" "$TENANT_USERS_MIGRATION"
        sed -i.bak "s|// \$table->timestamp('nusawork_integrated_at|\$table->timestamp('nusawork_integrated_at|g" "$TENANT_USERS_MIGRATION"
        rm -f "$TENANT_USERS_MIGRATION.bak"
    fi
    
    # Central users migration
    USERS_MIGRATION="$TARGET_DIR/database/migrations/0001_01_01_000000_create_users_table.php"
    if [ -f "$USERS_MIGRATION" ]; then
        sed -i.bak "s|// \$table->string('nusawork_id|\$table->string('nusawork_id|g" "$USERS_MIGRATION"
        rm -f "$USERS_MIGRATION.bak"
    fi
    
    # Tenant users migration
    TENANT_USER_MIGRATION="$TARGET_DIR/database/migrations/tenant/0001_01_01_000000_create_users_table.php"
    if [ -f "$TENANT_USER_MIGRATION" ]; then
        sed -i.bak "s|// \$table->string('nusawork_id|\$table->string('nusawork_id|g" "$TENANT_USER_MIGRATION"
        sed -i.bak "s|// \$table->boolean('is_nusawork_integrated|\$table->boolean('is_nusawork_integrated|g" "$TENANT_USER_MIGRATION"
        rm -f "$TENANT_USER_MIGRATION.bak"
    fi
    
    # Uncomment Nusawork in SyncOAuthDataToTenant listener
    LISTENER_FILE="$TARGET_DIR/app/Listeners/SyncOAuthDataToTenant.php"
    if [ -f "$LISTENER_FILE" ]; then
        sed -i.bak "s|// \$this->dispatchNusaworkSync|\$this->dispatchNusaworkSync|g" "$LISTENER_FILE"
        rm -f "$LISTENER_FILE.bak"
    fi
    
    echo -e "${GREEN}   ✓ Nusawork SSO integration enabled${NC}"
else
    echo -e "${YELLOW}[3/8] Skipping Nusawork SSO (not requested)...${NC}"
fi

# Install composer packages
echo -e "${YELLOW}[4/8] Installing composer packages...${NC}"
cd "$TARGET_DIR"
composer require stancl/tenancy:^3.9 laravel/passport:^12.0 spatie/laravel-permission:^6.0 owen-it/laravel-auditing:^14.0
echo -e "${GREEN}   ✓ Packages installed${NC}"

# Add environment variables
echo -e "${YELLOW}[5/8] Configuring environment...${NC}"
if ! grep -q "TENANT_DB_PREFIX" "$TARGET_DIR/.env" 2>/dev/null; then
    echo "" >> "$TARGET_DIR/.env"
    echo "# Tenant Configuration" >> "$TARGET_DIR/.env"
    echo "TENANT_DB_PREFIX=app_" >> "$TARGET_DIR/.env"
    echo "TENANT_CACHE_PREFIX=app_" >> "$TARGET_DIR/.env"
    echo "TENANT_STORAGE_PREFIX=app_" >> "$TARGET_DIR/.env"
    echo "TENANT_REDIS_PREFIX=app_" >> "$TARGET_DIR/.env"
fi

if $WITH_NUSAWORK; then
    if ! grep -q "NUSAWORK_SSO_ENABLED" "$TARGET_DIR/.env" 2>/dev/null; then
        echo "" >> "$TARGET_DIR/.env"
        echo "# Nusawork SSO Configuration" >> "$TARGET_DIR/.env"
        echo "NUSAWORK_SSO_ENABLED=true" >> "$TARGET_DIR/.env"
        echo "NUSAWORK_API_URL=" >> "$TARGET_DIR/.env"
    fi
fi

echo -e "${GREEN}   ✓ Environment configured${NC}"

# Register TenancyServiceProvider
echo -e "${YELLOW}[6/8] Registering TenancyServiceProvider...${NC}"
PROVIDERS_FILE="$TARGET_DIR/bootstrap/providers.php"
if [ -f "$PROVIDERS_FILE" ]; then
    if ! grep -q "TenancyServiceProvider" "$PROVIDERS_FILE"; then
        # Add provider before the closing bracket
        sed -i.bak 's/];/    App\\Providers\\TenancyServiceProvider::class,\n];/' "$PROVIDERS_FILE"
        rm -f "$PROVIDERS_FILE.bak"
    fi
fi
echo -e "${GREEN}   ✓ Provider registered${NC}"

# Publish Passport migrations first
echo -e "${YELLOW}[7/8] Running migrations...${NC}"
php artisan vendor:publish --tag=passport-migrations --force 2>/dev/null || true
php artisan migrate --force
echo -e "${GREEN}   ✓ Migrations completed${NC}"

# Setup Passport
echo -e "${YELLOW}[8/8] Setting up Laravel Passport...${NC}"
php artisan passport:keys --force 2>/dev/null || true
php artisan passport:client --personal --name="Personal Access Client" --no-interaction 2>/dev/null || echo -e "${YELLOW}   Note: Passport client may need manual setup${NC}"
echo -e "${GREEN}   ✓ Passport configured${NC}"

echo ""
echo -e "${GREEN}╔════════════════════════════════════════════╗${NC}"
echo -e "${GREEN}║   Installation Complete! 🎉                ║${NC}"
echo -e "${GREEN}╚════════════════════════════════════════════╝${NC}"
echo ""
echo -e "Project location: ${BLUE}$TARGET_DIR${NC}"

if $WITH_NUSAWORK; then
    echo -e "Nusawork SSO: ${GREEN}Enabled${NC}"
    echo ""
    echo -e "${YELLOW}Don't forget to configure NUSAWORK_API_URL in .env${NC}"
fi

echo ""
echo -e "${YELLOW}To start the server:${NC}"
echo "  cd $TARGET_DIR"
echo "  php artisan serve"
echo ""
echo -e "${GREEN}Happy coding! 🚀${NC}"
