"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.ROLE_PERMISSIONS = exports.ADMIN_ROLES = void 0;
exports.isValidAdminRole = isValidAdminRole;
exports.hasAdminPermission = hasAdminPermission;
exports.assertAdminPermission = assertAdminPermission;
exports.requireAdminPermission = requireAdminPermission;
exports.toIso = toIso;
exports.writeAdminAuditLog = writeAdminAuditLog;
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const helpers_1 = require("../utils/helpers");
exports.ADMIN_ROLES = [
    'super_admin',
    'finance_admin',
    'investment_manager',
    'support_admin',
    'compliance_officer',
    'developer',
];
exports.ROLE_PERMISSIONS = {
    super_admin: [
        'view_overview',
        'view_investors',
        'manage_investor_status',
        'review_kyc',
        'manage_packages',
        'view_subscriptions',
        'view_investments',
        'view_finance',
        'manage_withdrawals',
        'submit_performance',
        'approve_performance',
        'view_commissions',
        'manage_commissions',
        'view_referrals',
        'manage_referrals',
        'manage_admins',
        'view_audit_logs',
        'manage_platform_settings',
        'view_provider_status',
        'view_support',
        'manage_support',
    ],
    finance_admin: [
        'view_overview',
        'view_investors',
        'view_subscriptions',
        'view_investments',
        'view_finance',
        'manage_withdrawals',
        'view_commissions',
        'manage_commissions',
        'view_referrals',
        'manage_referrals',
    ],
    investment_manager: [
        'view_overview',
        'view_investments',
        'submit_performance',
        'approve_performance',
    ],
    support_admin: [
        'view_overview',
        'view_investors',
        'manage_investor_status',
        'view_subscriptions',
        'view_referrals',
        'view_support',
        'manage_support',
    ],
    compliance_officer: [
        'view_overview',
        'view_investors',
        'review_kyc',
        'view_finance',
        'view_referrals',
        'view_support',
    ],
    developer: [
        'view_overview',
        'view_commissions',
        'view_provider_status',
    ],
};
function isValidAdminRole(value) {
    return typeof value === 'string' && exports.ADMIN_ROLES.includes(value);
}
function hasAdminPermission(role, permission) {
    return exports.ROLE_PERMISSIONS[role].includes(permission);
}
function assertAdminPermission(roleClaim, permission) {
    if (!isValidAdminRole(roleClaim)) {
        throw new https_1.HttpsError('permission-denied', 'Administrator role is required.');
    }
    const allowed = exports.ROLE_PERMISSIONS[roleClaim];
    if (!allowed.includes(permission)) {
        throw new https_1.HttpsError('permission-denied', `Role ${roleClaim} does not have permission: ${permission}.`);
    }
    return roleClaim;
}
function requireAdminPermission(request, permission) {
    const uid = (0, helpers_1.requireAuth)(request);
    const role = assertAdminPermission(request.auth?.token?.adminRole, permission);
    return { uid, role };
}
function toIso(value) {
    if (!value)
        return null;
    if (typeof value === 'string')
        return value;
    if (value instanceof Date)
        return value.toISOString();
    if (typeof value.toDate === 'function') {
        return value.toDate().toISOString();
    }
    return null;
}
async function writeAdminAuditLog(params) {
    await firebase_1.db.collection('audit_logs').add({
        actorId: params.actorId,
        actorRole: params.actorRole,
        action: params.action,
        targetCollection: params.targetCollection,
        targetId: params.targetId,
        reason: params.reason ?? null,
        metadata: params.metadata ?? {},
        createdAt: firebase_1.FieldValue.serverTimestamp(),
    });
}
//# sourceMappingURL=rbac.js.map