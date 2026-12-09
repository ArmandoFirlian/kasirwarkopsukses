<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        if (Schema::hasTable('transactions') && ! Schema::hasColumn('transactions', 'client_ref')) {
            Schema::table('transactions', function (Blueprint $table) {
                $table->string('client_ref', 64)->nullable()->unique();
            });
        }
    }

    public function down(): void
    {
        if (Schema::hasTable('transactions') && Schema::hasColumn('transactions', 'client_ref')) {
            Schema::table('transactions', function (Blueprint $table) {
                $table->dropUnique(['client_ref']);
                $table->dropColumn('client_ref');
            });
        }
    }
};