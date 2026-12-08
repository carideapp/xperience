"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
const assert = __importStar(require("node:assert/strict"));
const node_test_1 = require("node:test");
const https_1 = require("firebase-functions/v2/https");
const flutterwave_1 = require("../src/payments/flutterwave");
(0, node_test_1.describe)('Virtual Account Helpers', () => {
    (0, node_test_1.describe)('validateBvn', () => {
        (0, node_test_1.it)('accepts a valid 11-digit BVN and trims surrounding whitespace', () => {
            assert.equal((0, flutterwave_1.validateBvn)('22345678901'), '22345678901');
            assert.equal((0, flutterwave_1.validateBvn)('  22345678901  '), '22345678901');
        });
        (0, node_test_1.it)('rejects non-string, empty, short, long, and non-numeric BVNs', () => {
            const invalidInputs = [
                undefined,
                null,
                12345678901,
                '',
                '   ',
                '1234567890', // 10 digits
                '123456789012', // 12 digits
                '2234567890a',
                '22345-67890',
                '2234 5678 901',
            ];
            for (const raw of invalidInputs) {
                assert.throws(() => (0, flutterwave_1.validateBvn)(raw), (err) => err instanceof https_1.HttpsError &&
                    err.code === 'invalid-argument' &&
                    err.message === 'Please enter a valid 11-digit BVN.');
            }
        });
    });
    (0, node_test_1.describe)('parseNigerianPhone', () => {
        (0, node_test_1.it)('parses +234, 234, leading-0, and 10-digit Nigerian numbers', () => {
            assert.deepEqual((0, flutterwave_1.parseNigerianPhone)('+2348012345678'), {
                country_code: '234',
                number: '8012345678',
            });
            assert.deepEqual((0, flutterwave_1.parseNigerianPhone)('2348012345678'), {
                country_code: '234',
                number: '8012345678',
            });
            assert.deepEqual((0, flutterwave_1.parseNigerianPhone)('08012345678'), {
                country_code: '234',
                number: '8012345678',
            });
            assert.deepEqual((0, flutterwave_1.parseNigerianPhone)('8012345678'), {
                country_code: '234',
                number: '8012345678',
            });
        });
        (0, node_test_1.it)('strips spaces, hyphens, parentheses, and dots before parsing', () => {
            assert.deepEqual((0, flutterwave_1.parseNigerianPhone)('+234 (801) 234-5678'), {
                country_code: '234',
                number: '8012345678',
            });
            assert.deepEqual((0, flutterwave_1.parseNigerianPhone)('0801-234-5678'), {
                country_code: '234',
                number: '8012345678',
            });
            assert.deepEqual((0, flutterwave_1.parseNigerianPhone)('0801.234.5678'), {
                country_code: '234',
                number: '8012345678',
            });
        });
        (0, node_test_1.it)('returns undefined for empty, nullish, non-Nigerian, or malformed phone numbers', () => {
            assert.equal((0, flutterwave_1.parseNigerianPhone)(undefined), undefined);
            assert.equal((0, flutterwave_1.parseNigerianPhone)(null), undefined);
            assert.equal((0, flutterwave_1.parseNigerianPhone)(''), undefined);
            assert.equal((0, flutterwave_1.parseNigerianPhone)('   '), undefined);
            assert.equal((0, flutterwave_1.parseNigerianPhone)('+14155552671'), undefined);
            assert.equal((0, flutterwave_1.parseNigerianPhone)('0801234567'), undefined); // too short
            assert.equal((0, flutterwave_1.parseNigerianPhone)('080123456789'), undefined); // too long
            assert.equal((0, flutterwave_1.parseNigerianPhone)('abc12345678'), undefined);
        });
    });
    (0, node_test_1.describe)('isPendingFlwChargeStatus', () => {
        (0, node_test_1.it)('returns true for in-flight Flutterwave charge statuses', () => {
            assert.equal((0, flutterwave_1.isPendingFlwChargeStatus)('pending'), true);
            assert.equal((0, flutterwave_1.isPendingFlwChargeStatus)('PENDING'), true);
            assert.equal((0, flutterwave_1.isPendingFlwChargeStatus)('processing'), true);
            assert.equal((0, flutterwave_1.isPendingFlwChargeStatus)('created'), true);
            assert.equal((0, flutterwave_1.isPendingFlwChargeStatus)('initiated'), true);
        });
        (0, node_test_1.it)('returns false for terminal or unknown statuses', () => {
            assert.equal((0, flutterwave_1.isPendingFlwChargeStatus)('succeeded'), false);
            assert.equal((0, flutterwave_1.isPendingFlwChargeStatus)('successful'), false);
            assert.equal((0, flutterwave_1.isPendingFlwChargeStatus)('failed'), false);
            assert.equal((0, flutterwave_1.isPendingFlwChargeStatus)('cancelled'), false);
            assert.equal((0, flutterwave_1.isPendingFlwChargeStatus)(''), false);
            assert.equal((0, flutterwave_1.isPendingFlwChargeStatus)(undefined), false);
        });
    });
    (0, node_test_1.describe)('assertSufficientWalletBalanceForSubscription', () => {
        (0, node_test_1.it)('passes when available balance equals or exceeds required amount', () => {
            assert.doesNotThrow(() => (0, flutterwave_1.assertSufficientWalletBalanceForSubscription)({
                currency: 'NGN',
                availableBalance: 25000,
                requiredAmount: 25000,
            }));
            assert.doesNotThrow(() => (0, flutterwave_1.assertSufficientWalletBalanceForSubscription)({
                currency: 'USD',
                availableBalance: 150.5,
                requiredAmount: 99.99,
            }));
        });
        (0, node_test_1.it)('throws failed-precondition with INSUFFICIENT_WALLET_BALANCE details when balance is short', () => {
            assert.throws(() => (0, flutterwave_1.assertSufficientWalletBalanceForSubscription)({
                currency: 'NGN',
                availableBalance: 10000,
                requiredAmount: 25000,
            }), (err) => {
                if (!(err instanceof https_1.HttpsError))
                    return false;
                const details = err.details;
                return (err.code === 'failed-precondition' &&
                    err.message ===
                        'Insufficient NGN wallet balance. Please fund your wallet to subscribe.' &&
                    details?.code === 'INSUFFICIENT_WALLET_BALANCE' &&
                    details?.currency === 'NGN' &&
                    details?.requiredAmount === 25000 &&
                    details?.availableBalance === 10000);
            });
        });
    });
});
//# sourceMappingURL=virtualAccount.test.js.map