import pg from 'pg';
import dotenv from 'dotenv';

dotenv.config();

const { Pool } = pg;

const pool = new Pool({
  host: process.env.PGHOST || 'localhost',
  port: Number(process.env.PGPORT) || 5432,
  user: process.env.PGUSER || 'postgres',
  password: process.env.PGPASSWORD,
  database: process.env.PGDATABASE || 'sporthub',
});

pool.connect()
  .then((client) => {
    console.log(`Connected to PostgreSQL database: ${process.env.PGDATABASE || 'sporthub'}`);
    client.release();
  })
  .catch((err) => {
    console.error('PostgreSQL Connection Error:', err.message);
  });

export default pool;