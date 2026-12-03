import path from 'path';
import swaggerJsdoc from 'swagger-jsdoc';
import { env } from './env';

const routeGlobs = [
  path.join(process.cwd(), 'src/routes/*.ts'),
  path.join(process.cwd(), 'dist/routes/*.js'),
  path.join(__dirname, '../routes/*.ts'),
  path.join(__dirname, '../routes/*.js'),
];

const options: swaggerJsdoc.Options = {
  definition: {
    openapi: '3.0.3',
    info: {
      title: 'EduFlow LMS API',
      version: '1.0.0',
      description:
        'REST API for EduFlow LMS. Most endpoints require a Bearer JWT access token. Role-specific routes require ADMIN, MENTOR, or STUDENT roles.',
      contact: { name: 'EduFlow LMS' },
    },
    servers: [
      { url: env.apiUrl, description: 'Configured API server' },
      { url: '/api', description: 'Same origin' },
    ],
    tags: [
      { name: 'Health', description: 'Liveness/readiness probes' },
      { name: 'Auth', description: 'Authentication and session endpoints' },
      { name: 'Admin', description: 'Admin management endpoints' },
      { name: 'Mentor', description: 'Mentor workspace endpoints' },
      { name: 'Student', description: 'Student workspace endpoints' },
      { name: 'Common', description: 'Authenticated shared endpoints' },
    ],
    components: {
      securitySchemes: {
        bearerAuth: { type: 'http', scheme: 'bearer', bearerFormat: 'JWT' },
      },
      schemas: {
        ErrorResponse: {
          type: 'object',
          properties: {
            success: { type: 'boolean', example: false },
            message: { type: 'string', example: 'Validation failed' },
            errors: { type: 'array', items: { type: 'object', additionalProperties: true } },
          },
        },
        SuccessMessage: {
          type: 'object',
          properties: {
            success: { type: 'boolean', example: true },
            message: { type: 'string' },
          },
        },
        LoginRequest: {
          type: 'object',
          required: ['identifier', 'password'],
          properties: {
            identifier: { type: 'string', example: 'student.alice@eduflow.app' },
            password: { type: 'string', format: 'password', example: 'Student@123' },
            rememberMe: { type: 'boolean', default: false },
          },
        },
        ChangePasswordRequest: {
          type: 'object',
          required: ['currentPassword', 'newPassword'],
          properties: {
            currentPassword: { type: 'string', format: 'password' },
            newPassword: { type: 'string', format: 'password' },
          },
        },
        ForgotPasswordRequest: {
          type: 'object',
          required: ['email'],
          properties: { email: { type: 'string', format: 'email' } },
        },
        ResetPasswordRequest: {
          type: 'object',
          required: ['token', 'password'],
          properties: {
            token: { type: 'string' },
            password: { type: 'string', format: 'password' },
          },
        },
        StudentStatusRequest: {
          type: 'object',
          required: ['status'],
          properties: {
            status: { type: 'string', enum: ['ACTIVE', 'ON_HOLD', 'DISCONTINUED', 'SUSPENDED', 'INACTIVE'] },
          },
        },
        AssignBatchRequest: {
          type: 'object',
          required: ['batchId'],
          properties: { batchId: { type: 'string', nullable: true } },
        },
        MarkAttendanceRequest: {
          type: 'object',
          required: ['batchId', 'date', 'records'],
          properties: {
            batchId: { type: 'string' },
            date: { type: 'string', format: 'date' },
            records: {
              type: 'array',
              items: {
                type: 'object',
                required: ['studentId', 'status'],
                properties: {
                  studentId: { type: 'string' },
                  status: { type: 'string', enum: ['PRESENT', 'ABSENT', 'LATE', 'LEAVE'] },
                  remarks: { type: 'string' },
                },
              },
            },
          },
        },
        GradeSubmissionRequest: {
          type: 'object',
          required: ['marks'],
          properties: {
            marks: { type: 'integer', minimum: 0 },
            feedback: { type: 'string' },
            status: { type: 'string', enum: ['APPROVED', 'REJECTED'] },
          },
        },
        LessonProgressRequest: {
          type: 'object',
          properties: {
            completed: { type: 'boolean', default: true },
            progressPercent: { type: 'integer', minimum: 0, maximum: 100 },
          },
        },
      },
      parameters: {
        IdParam: { name: 'id', in: 'path', required: true, schema: { type: 'string' } },
        BatchIdParam: { name: 'batchId', in: 'path', required: true, schema: { type: 'string' } },
        CourseIdParam: { name: 'courseId', in: 'path', required: true, schema: { type: 'string' } },
        ModuleIdParam: { name: 'moduleId', in: 'path', required: true, schema: { type: 'string' } },
        StudentIdParam: { name: 'studentId', in: 'path', required: true, schema: { type: 'string' } },
        SubmissionIdParam: { name: 'submissionId', in: 'path', required: true, schema: { type: 'string' } },
        LessonIdParam: { name: 'lessonId', in: 'path', required: true, schema: { type: 'string' } },
      },
      responses: {
        Unauthorized: { description: 'Missing or invalid authentication', content: { 'application/json': { schema: { $ref: '#/components/schemas/ErrorResponse' } } } },
        Forbidden: { description: 'Insufficient role/permissions', content: { 'application/json': { schema: { $ref: '#/components/schemas/ErrorResponse' } } } },
        NotFound: { description: 'Resource not found', content: { 'application/json': { schema: { $ref: '#/components/schemas/ErrorResponse' } } } },
        ValidationError: { description: 'Validation failed', content: { 'application/json': { schema: { $ref: '#/components/schemas/ErrorResponse' } } } },
      },
    },
    security: [{ bearerAuth: [] }],
  },
  apis: routeGlobs,
};

const rawSpec = swaggerJsdoc(options) as { paths?: Record<string, unknown> };

const normalizePaths = (spec: typeof rawSpec) => {
  if (!spec.paths) return spec;
  const normalized: Record<string, unknown> = {};
  for (const [route, value] of Object.entries(spec.paths)) {
    normalized[route.replace(/:([A-Za-z0-9_]+)/g, '{$1}')] = value;
  }
  spec.paths = normalized;
  return spec;
};

export const swaggerSpec = normalizePaths(rawSpec);
