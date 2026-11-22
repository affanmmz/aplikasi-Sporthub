import pg from 'pg';
import dotenv from 'dotenv';

dotenv.config();

const { Pool } = pg;
const pool = new Pool();

pool.on('connect', () => {
  console.log('Connected to PostgreSQL database: sporthub');
});

export default pool;