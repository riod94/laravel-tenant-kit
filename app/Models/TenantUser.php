<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Stancl\Tenancy\Database\Concerns\CentralConnection;

/**
 * TenantUser Model - Pivot between User and Tenant
 * 
 * This model manages the relationship between users and tenants,
 * including role assignments and tenant-specific user data.
 */
class TenantUser extends Model
{
    use CentralConnection;

    /**
     * The table associated with the model.
     *
     * @var string
     */
    protected $table = 'tenant_users';

    /**
     * The attributes that are mass assignable.
     *
     * @var array<int, string>
     */
    protected $guarded = [];

    /**
     * The attributes that should be cast.
     *
     * @var array<string, string>
     */
    protected $casts = [
        'is_owner' => 'boolean',
        'tenant_join_date' => 'datetime',
        'last_login_at' => 'datetime',
    ];

    /**
     * Get the tenant that owns the tenant user.
     */
    public function tenant(): BelongsTo
    {
        return $this->belongsTo(Tenant::class, 'tenant_id', 'id');
    }

    /**
     * Get the user that owns the tenant user.
     */
    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class, 'global_user_id', 'global_id');
    }

    /**
     * Check if user has super admin role in this tenant
     *
     * @return bool
     */
    public function isSuperAdmin(): bool
    {
        return $this->role === 'super_admin';
    }

    /**
     * Check if user has a specific role
     *
     * @param string $role
     * @return bool
     */
    public function hasRole(string $role): bool
    {
        return $this->role === $role;
    }

    // =====================================================
    // OPTIONAL: Nusawork Integration Methods
    // Uncomment these methods if integrating with Nusawork
    // =====================================================

    /*
    protected $casts = [
        'is_owner' => 'boolean',
        'is_nusawork_integrated' => 'boolean',
        'tenant_join_date' => 'datetime',
        'last_login_at' => 'datetime',
        'nusawork_integrated_at' => 'datetime',
    ];

    public function getDomainUrl(): ?string
    {
        if (!$this->nusawork_id) {
            return null;
        }

        $nusaworkData = explode('|', $this->nusawork_id);
        return $nusaworkData[0] ?? null;
    }

    public function getUserIdNusawork(): ?string
    {
        if (!$this->nusawork_id) {
            return null;
        }

        $nusaworkData = explode('|', $this->nusawork_id);
        return $nusaworkData[1] ?? null;
    }

    public function isNusaworkIntegrated(): bool
    {
        return $this->is_nusawork_integrated && !empty($this->nusawork_id);
    }
    */
}
