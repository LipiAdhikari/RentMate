<?php

use Illuminate\Foundation\Inspiring;
use Illuminate\Support\Facades\Artisan;
use Illuminate\Support\Facades\DB;

Artisan::command('inspire', function () {
    $this->comment(Inspiring::quote());
})->purpose('Display an inspiring quote');

// Lets RentMate share a Postgres database with another app, in its own schema.
Artisan::command('db:ensure-schema', function () {
    $schema = (string) config('database.connections.pgsql.search_path');

    if (DB::getDriverName() !== 'pgsql' || $schema === 'public') {
        return;
    }

    if (! preg_match('/^[a-z_][a-z0-9_]*$/', $schema)) {
        $this->error('DB_SEARCH_PATH must be a single lowercase schema name.');

        return 1;
    }

    DB::statement("create schema if not exists \"{$schema}\"");
    $this->info("Schema {$schema} is ready.");
})->purpose('Create the Postgres schema named by DB_SEARCH_PATH');
