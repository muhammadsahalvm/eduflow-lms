const { PrismaClient } = require('@prisma/client');

const prisma = new PrismaClient();

(async () => {
  try {
    const result = await prisma.$runCommandRaw({
      replSetInitiate: {
        _id: 'rs0',
        members: [{ _id: 0, host: '127.0.0.1:27017' }],
      },
    });
    console.log('replSetInitiate:', JSON.stringify(result));
  } catch (error) {
    console.error('replSetInitiate failed:', error.message);
    process.exitCode = 1;
  } finally {
    await prisma.$disconnect();
  }
})();
