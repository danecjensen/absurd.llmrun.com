# Deploying Absurd to Supabase

This guide walks you through deploying Absurd as a single Postgres database on Supabase.

## Prerequisites

- A Supabase account (sign up at https://supabase.com)
- Supabase CLI installed (optional, but recommended)
- Node.js installed (for TypeScript SDK usage)

## Overview

Absurd is fully compatible with Supabase's Postgres environment. The deployment consists of:

1. Creating a Supabase project
2. Running the Absurd schema migration
3. Connecting your application workers to the Supabase database

## Option 1: Deploy with Supabase CLI (Recommended)

### 1. Install Supabase CLI

```bash
npm install -g supabase
```

Or using Homebrew:

```bash
brew install supabase/tap/supabase
```

### 2. Link to Your Supabase Project

Create a new project on https://supabase.com/dashboard or link to an existing one:

```bash
# Login to Supabase
supabase login

# Link to your project
supabase link --project-ref your-project-ref
```

You can find your project ref in your Supabase project settings under "Project Settings" → "General".

### 3. Run Migrations

```bash
# Push the migration to your Supabase database
supabase db push
```

This will apply the initial Absurd schema to your Supabase Postgres database.

### 4. Create Your First Queue

Using the TypeScript SDK or directly via SQL:

```sql
SELECT absurd.create_queue('default');
```

## Option 2: Deploy via Supabase Dashboard

### 1. Create a New Supabase Project

1. Go to https://supabase.com/dashboard
2. Click "New Project"
3. Fill in your project details
4. Wait for the database to be provisioned

### 2. Run the Migration SQL

1. Navigate to the SQL Editor in your Supabase dashboard
2. Click "New Query"
3. Copy the contents of `supabase/migrations/20250101000000_initial_absurd_schema.sql`
4. Paste into the editor and click "Run"

### 3. Create Your First Queue

In the SQL Editor, run:

```sql
SELECT absurd.create_queue('default');
```

## Connecting Your Application

### Get Your Database Connection String

1. Go to your Supabase project settings
2. Navigate to "Database" → "Connection string"
3. Copy the connection string (choose "URI" format)
4. Replace `[YOUR-PASSWORD]` with your actual database password

The connection string will look like:

```
postgresql://postgres:[YOUR-PASSWORD]@db.xxxxxxxxxxxxx.supabase.co:5432/postgres
```

### Using the TypeScript SDK

Create a `.env` file in your project:

```bash
DATABASE_URL=postgresql://postgres:[YOUR-PASSWORD]@db.xxxxxxxxxxxxx.supabase.co:5432/postgres
```

Then in your TypeScript code:

```typescript
import { Absurd } from 'absurd';

const app = new Absurd({
  db: process.env.DATABASE_URL,
  queueName: 'default',
});

// Register your tasks
app.registerTask({ name: 'my-task' }, async (params, ctx) => {
  // Your task logic here
});

// Start the worker
await app.startWorker();
```

## Connection Pooling

Supabase provides two types of connection strings:

1. **Direct Connection** (Port 5432) - For serverless functions and one-off scripts
2. **Connection Pooler** (Port 6543) - For persistent connections and applications

For Absurd workers, we recommend using the **direct connection** (port 5432) as workers typically maintain persistent connections.

## Security Considerations

### Row Level Security (RLS)

By default, Supabase enables Row Level Security on the `public` schema. Since Absurd uses its own `absurd` schema, RLS doesn't affect it directly. However, if you want to expose Absurd functions via Supabase's REST API, you'll need to configure appropriate policies.

For internal worker usage (recommended), you can connect directly using the `postgres` role which has full access.

### API Access

If you want to spawn tasks from your Supabase Edge Functions or client applications:

1. Create a service role client with your service role key
2. Use the PostgREST API to call Absurd functions

Example using the Supabase client:

```typescript
import { createClient } from '@supabase/supabase-js'

const supabase = createClient(
  'https://xxxxxxxxxxxxx.supabase.co',
  'your-service-role-key'
)

// Spawn a task via RPC
const { data, error } = await supabase.rpc('absurd.spawn_task', {
  p_queue_name: 'default',
  p_task_name: 'my-task',
  p_params: { foo: 'bar' },
  p_options: {}
})
```

## Local Development

You can run Supabase locally for development:

```bash
# Start local Supabase
supabase start

# Your local connection string will be:
# postgresql://postgres:postgres@localhost:54322/postgres

# Push migrations to local database
supabase db push
```

## Monitoring with Habitat

Absurd's Habitat UI can connect to your Supabase database for monitoring:

```bash
cd habitat
./bin/habitat run \
  -db-host db.xxxxxxxxxxxxx.supabase.co \
  -db-port 5432 \
  -db-name postgres \
  -db-user postgres \
  -db-password your-password
```

Or using the full connection string:

```bash
./bin/habitat run -db-url "$DATABASE_URL"
```

## Cleanup and Maintenance

Set up periodic cleanup of old tasks and events. You can create a Supabase Edge Function or cron job:

```sql
-- Clean up tasks older than 7 days
SELECT absurd.cleanup_tasks('default', 604800);

-- Clean up events older than 7 days
SELECT absurd.cleanup_events('default', 604800);
```

You can schedule this using Supabase's pg_cron extension:

```sql
-- Enable pg_cron extension
CREATE EXTENSION IF NOT EXISTS pg_cron;

-- Schedule daily cleanup at 2 AM
SELECT cron.schedule(
  'absurd-cleanup-default',
  '0 2 * * *',
  $$SELECT absurd.cleanup_tasks('default', 604800)$$
);
```

## Production Recommendations

1. **Use Connection Pooling**: For high-traffic applications, use Supabase's connection pooler
2. **Set Up Monitoring**: Use Habitat or custom dashboards to monitor task execution
3. **Configure Retries**: Set appropriate retry strategies for your tasks
4. **Regular Cleanup**: Schedule cleanup jobs to prevent unbounded data growth
5. **Backups**: Ensure Supabase's automatic backups are enabled (enabled by default)
6. **Resource Limits**: Monitor your database usage via Supabase dashboard

## Troubleshooting

### Connection Issues

If you're having trouble connecting:

1. Verify your connection string is correct
2. Check that your IP is allowed (Supabase allows all IPs by default)
3. Ensure you're using the correct password
4. Try the direct connection (port 5432) instead of pooler (port 6543)

### Migration Errors

If migrations fail:

1. Check Postgres version compatibility (Supabase uses Postgres 15)
2. Verify the `uuid-ossp` extension is available (it should be pre-installed)
3. Check for conflicting schema names

### Performance Issues

1. Monitor your database metrics in Supabase dashboard
2. Consider upgrading your Supabase plan for more resources
3. Review your task retry strategies to avoid excessive retries
4. Implement appropriate cleanup policies

## Next Steps

- Read the main [README.md](README.md) for Absurd usage examples
- Explore the TypeScript SDK in `sdks/typescript/`
- Set up Habitat for monitoring your workflows
- Check out example workflows in `sdks/typescript/examples/`

## Support

- Absurd Issues: https://github.com/earendil-works/absurd/issues
- Supabase Documentation: https://supabase.com/docs
- Supabase Support: https://supabase.com/support
