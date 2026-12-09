<?php

namespace Tests\Feature;

use App\Models\Product;
use App\Models\Transaction;
use App\Models\User;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Laravel\Sanctum\Sanctum;
use Tests\TestCase;

class PosTransactionTest extends TestCase
{
    use RefreshDatabase;

    public function test_kasir_can_create_pos_transaction(): void
    {
        $product = Product::factory()->create(['price' => 8000, 'stock' => 10]);
        Sanctum::actingAs(User::factory()->kasir()->create());

        $this->postJson('/api/v1/transactions', [
            'items' => [['product_id' => $product->id, 'quantity' => 2]],
            'pay_amount' => 20000,
            'payment_method' => 'cash',
        ])
            ->assertStatus(201)
            ->assertJsonPath('data.total_price', 16000)
            ->assertJsonPath('data.change_amount', 4000)
            ->assertJsonPath('data.status', 'completed');

        $this->assertSame(8, $product->fresh()->stock);
    }

    public function test_insufficient_payment_is_rejected(): void
    {
        $product = Product::factory()->create(['price' => 10000, 'stock' => 10]);
        Sanctum::actingAs(User::factory()->kasir()->create());

        $this->postJson('/api/v1/transactions', [
            'items' => [['product_id' => $product->id, 'quantity' => 1]],
            'pay_amount' => 5000,
            'payment_method' => 'cash',
        ])->assertStatus(422);

        $this->assertSame(10, $product->fresh()->stock);
        $this->assertSame(0, Transaction::count());
    }

    public function test_admin_can_create_pos_transaction(): void
    {
        $product = Product::factory()->create(['price' => 10000, 'stock' => 10]);
        Sanctum::actingAs(User::factory()->admin()->create());

        $this->postJson('/api/v1/transactions', [
            'items' => [['product_id' => $product->id, 'quantity' => 1]],
            'pay_amount' => 20000,
            'payment_method' => 'cash',
        ])->assertStatus(201);
    }

    public function test_kasir_can_view_transactions(): void
    {
        Sanctum::actingAs(User::factory()->kasir()->create());

        $this->getJson('/api/v1/transactions')->assertOk();
    }

    public function test_duplicate_client_ref_returns_existing_transaction_without_deducting_stock_twice(): void
    {
        $product = Product::factory()->create(['price' => 10000, 'stock' => 10]);
        Sanctum::actingAs(User::factory()->kasir()->create());

        $payload = [
            'client_ref' => '550e8400-e29b-41d4-a716-446655440000',
            'items' => [['product_id' => $product->id, 'quantity' => 2]],
            'pay_amount' => 25000,
            'payment_method' => 'cash',
        ];

        $first = $this->postJson('/api/v1/transactions', $payload)
            ->assertStatus(201);

        $second = $this->postJson('/api/v1/transactions', $payload)
            ->assertStatus(200);

        $this->assertSame($first->json('data.id'), $second->json('data.id'));
        $this->assertSame($first->json('data.invoice_number'), $second->json('data.invoice_number'));
        $this->assertSame(8, $product->fresh()->stock);
        $this->assertSame(1, Transaction::count());
    }
}