<?php

namespace Tests\Feature;

use App\Models\Category;
use App\Models\Product;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class CategoryTest extends TestCase
{
    use RefreshDatabase;

    public function test_admin_can_create_category_with_generated_slug(): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson('/api/v1/categories', ['name' => 'Kopi Susu'])
            ->assertCreated()
            ->assertJsonPath('data.name', 'Kopi Susu')
            ->assertJsonPath('data.slug', 'kopi-susu');
    }

    public function test_admin_can_list_categories(): void
    {
        Category::create(['name' => 'Teh']);
        Category::create(['name' => 'Kopi']);

        Sanctum::actingAs(User::factory()->admin()->create());

        $this->getJson('/api/v1/categories')
            ->assertOk()
            ->assertJsonCount(2, 'data')
            ->assertJsonPath('data.0.name', 'Kopi');
    }

    public function test_admin_can_view_category_detail(): void
    {
        $category = Category::create(['name' => 'Kopi']);

        Sanctum::actingAs(User::factory()->admin()->create());

        $this->getJson("/api/v1/categories/{$category->id}")
            ->assertOk()
            ->assertJsonPath('data.id', $category->id)
            ->assertJsonPath('data.slug', 'kopi');
    }

    public function test_admin_can_update_category_and_regenerate_slug(): void
    {
        $category = Category::create(['name' => 'Kopi Lama']);

        Sanctum::actingAs(User::factory()->admin()->create());

        $this->putJson("/api/v1/categories/{$category->id}", ['name' => 'Kopi Baru'])
            ->assertOk()
            ->assertJsonPath('data.name', 'Kopi Baru')
            ->assertJsonPath('data.slug', 'kopi-baru');
    }

    public function test_category_cannot_be_updated_to_an_existing_slug(): void
    {
        Category::create(['name' => 'Kopi']);
        $category = Category::create(['name' => 'Teh']);

        Sanctum::actingAs(User::factory()->admin()->create());

        $this->putJson("/api/v1/categories/{$category->id}", ['name' => 'Kopi'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('slug');

        $this->assertDatabaseHas('categories', [
            'id' => $category->id,
            'name' => 'Teh',
            'slug' => 'teh',
        ]);
    }

    public function test_update_ignores_the_category_own_slug_for_uniqueness(): void
    {
        $category = Category::create(['name' => 'Kopi']);
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->putJson("/api/v1/categories/{$category->id}", ['name' => 'Kopi'])
            ->assertOk()
            ->assertJsonPath('data.slug', 'kopi');
    }

    public function test_admin_can_delete_category_without_products(): void
    {
        $category = Category::create(['name' => 'Kopi']);

        Sanctum::actingAs(User::factory()->admin()->create());

        $this->deleteJson("/api/v1/categories/{$category->id}")
            ->assertOk();

        $this->assertDatabaseMissing('categories', ['id' => $category->id]);
    }

    public function test_category_in_use_by_products_cannot_be_deleted(): void
    {
        $category = Category::create(['name' => 'Kopi']);
        Product::factory()->create(['category_id' => $category->id]);

        Sanctum::actingAs(User::factory()->admin()->create());

        $this->deleteJson("/api/v1/categories/{$category->id}")
            ->assertStatus(409)
            ->assertJsonPath('status', 'error')
            ->assertJsonPath('message', 'Kategori masih digunakan oleh produk.');

        $this->assertDatabaseHas('categories', ['id' => $category->id]);
    }

    public function test_kasir_can_list_categories(): void
    {
        Category::create(['name' => 'Kopi']);
        Sanctum::actingAs(User::factory()->kasir()->create());

        $this->getJson('/api/v1/categories')->assertOk();
    }

    public function test_kasir_can_view_category_detail(): void
    {
        $category = Category::create(['name' => 'Kopi']);
        Sanctum::actingAs(User::factory()->kasir()->create());

        $this->getJson("/api/v1/categories/{$category->id}")
            ->assertOk()
            ->assertJsonPath('data.id', $category->id)
            ->assertJsonPath('data.name', 'Kopi')
            ->assertJsonPath('data.slug', 'kopi');
    }

    public function test_kasir_cannot_create_category(): void
    {
        Sanctum::actingAs(User::factory()->kasir()->create());

        $this->postJson('/api/v1/categories', ['name' => 'Kopi'])->assertForbidden();
    }

    public function test_kasir_cannot_update_category(): void
    {
        $category = Category::create(['name' => 'Kopi']);
        Sanctum::actingAs(User::factory()->kasir()->create());

        $this->putJson("/api/v1/categories/{$category->id}", ['name' => 'Teh'])
            ->assertForbidden();
    }

    public function test_kasir_cannot_delete_category(): void
    {
        $category = Category::create(['name' => 'Kopi']);
        Sanctum::actingAs(User::factory()->kasir()->create());

        $this->deleteJson("/api/v1/categories/{$category->id}")->assertForbidden();
    }

    public function test_category_name_is_required(): void
    {
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson('/api/v1/categories', [])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('name');
    }

    public function test_category_slug_must_be_unique(): void
    {
        Category::create(['name' => 'Kopi Susu']);
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson('/api/v1/categories', ['name' => 'Kopi-Susu'])
            ->assertUnprocessable()
            ->assertJsonValidationErrors('slug');
    }

    public function test_unauthenticated_user_cannot_access_categories(): void
    {
        $this->getJson('/api/v1/categories')->assertUnauthorized();
        $this->getJson('/api/v1/categories/1')->assertUnauthorized();
        $this->postJson('/api/v1/categories', ['name' => 'Kopi'])->assertUnauthorized();
        $this->putJson('/api/v1/categories/1', ['name' => 'Teh'])->assertUnauthorized();
        $this->deleteJson('/api/v1/categories/1')->assertUnauthorized();
    }
}
