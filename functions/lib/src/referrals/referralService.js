"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.getReferralDashboard = exports.validateReferralCode = void 0;
exports.parseReferralConfig = parseReferralConfig;
exports.getReferralConfig = getReferralConfig;
exports.ensureUserReferralInitialized = ensureUserReferralInitialized;
exports.creditDirectReferralCommissionInTx = creditDirectReferralCommissionInTx;
exports.processProfitShareForPerformance = processProfitShareForPerformance;
exports.processProfitShareRevision = processProfitShareRevision;
const https_1 = require("firebase-functions/v2/https");
const firebase_1 = require("../config/firebase");
const helpers_1 = require("../utils/helpers");
const rbac_1 = require("../admin/rbac");
const referralLogic_1 = require("./referralLogic");
function parseReferralConfig(data) {
    if (!data) {
        return {
            configured: false,
            enabled: false,
            directCommissionPercent: null,
            profitSharePercent: null,
            referralBaseUrl: null,
        };
    }
    const directRaw = data.directCommissionPercent;
    const profitRaw = data.profitSharePercent;
    const directCommissionPercent = typeof directRaw === 'number' && Number.isFinite(directRaw) && directRaw >= 0 && directRaw <= 100
        ? directRaw
        : null;
    const profitSharePercent = typeof profitRaw === 'number' && Number.isFinite(profitRaw) && profitRaw >= 0 && profitRaw <= 100
        ? profitRaw
        : null;
    const referralBaseUrl = typeof data.referralBaseUrl === 'string' && data.referralBaseUrl.trim().length > 0
        ? data.referralBaseUrl.trim()
        : null;
    const configured = directCommissionPercent !== null && profitSharePercent !== null;
    return {
        configured,
        enabled: configured && data.enabled === true,
        directCommissionPercent,
        profitSharePercent,
        referralBaseUrl,
    };
}
async function getReferralConfig(firestoreDb = firebase_1.db) {
    const snap = await firestoreDb
        .collection('platform_settings')
        .doc('referral_config')
        .get();
    return parseReferralConfig(snap.exists ? snap.data() : null);
}
async function ensureUserReferralInitialized(userId, displayName) {
    const userRef = firebase_1.db.collection('users').doc(userId);
    const referralWalletRef = firebase_1.db.collection('referral_wallets').doc(userId);
    for (let attempt = 0; attempt < 3; attempt++) {
        const candidates = Array.from({ length: 5 }, () => (0, referralLogic_1.generateReferralCodeCandidate)());
        try {
            const assignedCode = await firebase_1.db.runTransaction(async (trx) => {
                const [userSnap, walletSnap, ...candidateSnaps] = await Promise.all([
                    trx.get(userRef),
                    trx.get(referralWalletRef),
                    ...candidates.map((c) => trx.get(firebase_1.db.collection('referral_codes').doc(c))),
                ]);
                const now = firebase_1.Timestamp.now();
                const existingCode = userSnap.exists && typeof userSnap.data()?.referralCode === 'string'
                    ? (0, referralLogic_1.normalizeReferralCode)(userSnap.data().referralCode)
                    : null;
                let existingCodeSnap = null;
                if (existingCode) {
                    existingCodeSnap = await trx.get(firebase_1.db.collection('referral_codes').doc(existingCode));
                }
                let finalCode = existingCode;
                if (!finalCode) {
                    const freeIndex = candidateSnaps.findIndex((s) => !s.exists);
                    if (freeIndex === -1) {
                        throw new Error('REFERRAL_CODE_COLLISION');
                    }
                    finalCode = candidates[freeIndex];
                }
                if (userSnap.exists && !existingCode) {
                    trx.update(userRef, {
                        referralCode: finalCode,
                    });
                }
                else if (!userSnap.exists) {
                    trx.set(userRef, {
                        uid: userId,
                        firstName: displayName?.trim() || 'Investor',
                        referralCode: finalCode,
                        createdAt: now,
                    }, { merge: true });
                }
                if (!existingCodeSnap || !existingCodeSnap.exists) {
                    trx.set(firebase_1.db.collection('referral_codes').doc(finalCode), {
                        code: finalCode,
                        userId,
                        createdAt: now,
                    }, { merge: true });
                }
                if (!walletSnap.exists) {
                    trx.set(referralWalletRef, (0, referralLogic_1.buildInitialReferralWallet)(userId, now));
                }
                return finalCode;
            });
            return { referralCode: assignedCode };
        }
        catch (err) {
            if (err instanceof Error && err.message === 'REFERRAL_CODE_COLLISION' && attempt < 2) {
                continue;
            }
            throw err;
        }
    }
    throw new https_1.HttpsError('internal', 'Unable to initialize referral profile. Please try again.');
}
exports.validateReferralCode = (0, https_1.onCall)(async (request) => {
    const data = (request.data ?? {});
    const normalized = (0, referralLogic_1.normalizeReferralCode)(data.code);
    if (!normalized) {
        return {
            valid: false,
            reason: 'Please enter a valid referral code (6-16 letters or numbers).',
        };
    }
    const codeSnap = await firebase_1.db.collection('referral_codes').doc(normalized).get();
    if (!codeSnap.exists) {
        return {
            valid: false,
            reason: 'Referral code not found.',
        };
    }
    const referrerId = String(codeSnap.data()?.userId ?? '').trim();
    if (!referrerId) {
        return {
            valid: false,
            reason: 'Referral code is not valid.',
        };
    }
    if (request.auth?.uid && referrerId === request.auth.uid) {
        return {
            valid: false,
            reason: 'You cannot use your own referral code.',
        };
    }
    const referrerSnap = await firebase_1.db.collection('users').doc(referrerId).get();
    if (!referrerSnap.exists) {
        return {
            valid: false,
            reason: 'Referrer account is unavailable.',
        };
    }
    const accountStatus = String(referrerSnap.data()?.accountStatus ?? 'active');
    if (accountStatus === 'suspended' || accountStatus === 'closed') {
        return {
            valid: false,
            reason: 'This referral code is currently inactive.',
        };
    }
    const referrerFirstName = String(referrerSnap.data()?.firstName ?? 'Investor').trim() || 'Investor';
    return {
        valid: true,
        code: normalized,
        referrerFirstName,
    };
});
function formatProfitShareWindowMessage(evalResult) {
    if (!evalResult.isConfigured) {
        return 'Profit share withdrawal window is not configured yet.';
    }
    if (evalResult.isOpen) {
        return `Profit share withdrawals are open now (${evalResult.openTimeLabel}–${evalResult.closeTimeLabel} ${evalResult.businessTimezone}).`;
    }
    return `Profit share withdrawals are available on Saturdays (${evalResult.openTimeLabel}–${evalResult.closeTimeLabel} ${evalResult.businessTimezone}).`;
}
exports.getReferralDashboard = (0, https_1.onCall)(async (request) => {
    const uid = (0, helpers_1.requireAuth)(request);
    const data = (request.data ?? {});
    const rawLimit = Number(data.referralsLimit ?? 20);
    const referralsLimit = Number.isFinite(rawLimit)
        ? Math.max(1, Math.min(100, Math.floor(rawLimit)))
        : 20;
    const cursorId = data.referralsCursor?.trim() || null;
    const { referralCode } = await ensureUserReferralInitialized(uid);
    let referralsQuery = firebase_1.db
        .collection('referrals')
        .where('referrerId', '==', uid)
        .orderBy('registeredAt', 'desc')
        .limit(referralsLimit + 1);
    if (cursorId) {
        const cursorSnap = await firebase_1.db.collection('referrals').doc(cursorId).get();
        if (cursorSnap.exists && cursorSnap.data()?.referrerId === uid) {
            referralsQuery = referralsQuery.startAfter(cursorSnap);
        }
    }
    const [referralConfig, globalSettingsSnap, walletSnap, referralsPageSnap, allReferralsSummarySnap, directTxSnap, profitShareTxSnap,] = await Promise.all([
        getReferralConfig(firebase_1.db),
        firebase_1.db.collection('platform_settings').doc('global').get(),
        firebase_1.db.collection('referral_wallets').doc(uid).get(),
        referralsQuery.get(),
        firebase_1.db
            .collection('referrals')
            .where('referrerId', '==', uid)
            .select('subscriptionStatus', 'investmentStatus')
            .get(),
        firebase_1.db
            .collection('referral_wallet_transactions')
            .where('userId', '==', uid)
            .where('walletType', '==', 'direct_referral')
            .orderBy('createdAt', 'desc')
            .limit(30)
            .get(),
        firebase_1.db
            .collection('referral_wallet_transactions')
            .where('userId', '==', uid)
            .where('walletType', '==', 'profit_share')
            .orderBy('createdAt', 'desc')
            .limit(30)
            .get(),
    ]);
    const windowEval = (0, helpers_1.evaluateSaturdayWindow)(new Date(), globalSettingsSnap.exists ? globalSettingsSnap.data() : null);
    const walletData = walletSnap.exists ? walletSnap.data() : null;
    const directReferral = (0, referralLogic_1.normalizeReferralBucket)(walletData?.directReferral);
    const profitShare = (0, referralLogic_1.normalizeReferralBucket)(walletData?.profitShare);
    const hasMore = referralsPageSnap.docs.length > referralsLimit;
    const pageDocs = hasMore
        ? referralsPageSnap.docs.slice(0, referralsLimit)
        : referralsPageSnap.docs;
    const nextReferralsCursor = hasMore ? pageDocs[pageDocs.length - 1].id : null;
    const referrals = pageDocs.map((doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            referredDisplayName: String(d.referredDisplayName ?? 'Investor'),
            registeredAt: (0, rbac_1.toIso)(d.registeredAt),
            subscriptionStatus: String(d.subscriptionStatus ?? 'none'),
            selectedPackageName: d.selectedPackageName ?? null,
            investmentStatus: String(d.investmentStatus ?? 'none'),
            totalEligibleProfitNgn: (0, helpers_1.roundMoney)(Number(d.totalEligibleProfitNgn ?? 0)),
            totalEligibleProfitUsd: (0, helpers_1.roundMoney)(Number(d.totalEligibleProfitUsd ?? 0)),
            totalDirectCommissionNgn: (0, helpers_1.roundMoney)(Number(d.totalDirectCommissionNgn ?? 0)),
            totalDirectCommissionUsd: (0, helpers_1.roundMoney)(Number(d.totalDirectCommissionUsd ?? 0)),
            totalProfitShareCommissionNgn: (0, helpers_1.roundMoney)(Number(d.totalProfitShareCommissionNgn ?? 0)),
            totalProfitShareCommissionUsd: (0, helpers_1.roundMoney)(Number(d.totalProfitShareCommissionUsd ?? 0)),
        };
    });
    let activeReferralsCount = 0;
    for (const doc of allReferralsSummarySnap.docs) {
        const d = doc.data();
        if (d.subscriptionStatus === 'active' || d.investmentStatus === 'active') {
            activeReferralsCount++;
        }
    }
    const mapTx = (doc) => {
        const d = doc.data();
        return {
            id: doc.id,
            walletType: String(d.walletType ?? ''),
            kind: String(d.kind ?? ''),
            currency: String(d.currency ?? 'NGN'),
            amount: (0, helpers_1.roundMoney)(Number(d.amount ?? 0)),
            status: String(d.status ?? ''),
            reference: String(d.reference ?? doc.id),
            description: String(d.description ?? ''),
            createdAt: (0, rbac_1.toIso)(d.createdAt),
        };
    };
    const referralLink = referralConfig.referralBaseUrl
        ? `${referralConfig.referralBaseUrl.replace(/\/$/, '')}/r/${referralCode}`
        : null;
    return {
        referralCode,
        referralLink,
        config: referralConfig,
        summary: {
            totalReferrals: allReferralsSummarySnap.size,
            activeReferrals: activeReferralsCount,
        },
        wallets: {
            directReferral,
            profitShare,
        },
        profitShareWithdrawalWindow: {
            isConfigured: windowEval.isConfigured,
            isOpen: windowEval.isOpen,
            businessTimezone: windowEval.businessTimezone,
            openTimeLabel: windowEval.openTimeLabel,
            closeTimeLabel: windowEval.closeTimeLabel,
            nextOpenAt: windowEval.nextWindowOpensAt,
            message: formatProfitShareWindowMessage(windowEval),
        },
        referrals,
        nextReferralsCursor,
        directReferralTransactions: directTxSnap.docs.map(mapTx),
        profitShareTransactions: profitShareTxSnap.docs.map(mapTx),
    };
});
function creditDirectReferralCommissionInTx(params) {
    const { trx, txRef, subscriberUid, paidAmount, currency, packageId, packageName, nowTs, userSnap, referralConfigSnap, referralSnap, existingCommissionSnap, referrerWalletSnap, } = params;
    const referredBy = userSnap.exists && typeof userSnap.data()?.referredBy === 'string'
        ? String(userSnap.data().referredBy).trim()
        : '';
    if (!referredBy || referredBy === subscriberUid) {
        return { credited: false, commissionAmount: 0, referrerId: null };
    }
    const config = parseReferralConfig(referralConfigSnap.exists ? referralConfigSnap.data() : null);
    let commissionAmount = 0;
    let credited = false;
    if (!existingCommissionSnap.exists &&
        config.configured &&
        config.enabled &&
        config.directCommissionPercent !== null &&
        config.directCommissionPercent > 0) {
        commissionAmount = (0, referralLogic_1.calculateCommissionAmount)(paidAmount, config.directCommissionPercent);
        if (commissionAmount > 0) {
            credited = true;
            const commId = `dir_${txRef}`;
            const wtxId = `refdir_${txRef}`;
            trx.set(firebase_1.db.collection('referral_commissions').doc(commId), {
                referrerId: referredBy,
                referredUserId: subscriberUid,
                type: 'direct_referral',
                entryKind: 'credit',
                status: 'credited',
                currency,
                baseAmount: (0, helpers_1.roundMoney)(paidAmount),
                ratePercent: config.directCommissionPercent,
                commissionAmount,
                sourceCollection: 'subscriptions',
                sourceId: txRef,
                packageId,
                packageName,
                createdAt: nowTs,
            });
            const referrerWalletRef = firebase_1.db.collection('referral_wallets').doc(referredBy);
            const baseWallet = referrerWalletSnap?.exists
                ? referrerWalletSnap.data()
                : (0, referralLogic_1.buildInitialReferralWallet)(referredBy, nowTs);
            const currentDirect = (0, referralLogic_1.normalizeReferralBucket)(baseWallet.directReferral);
            const currentProfitShare = (0, referralLogic_1.normalizeReferralBucket)(baseWallet.profitShare);
            const updatedDirect = (0, referralLogic_1.applyWalletCredit)(currentDirect, currency, commissionAmount);
            trx.set(referrerWalletRef, {
                userId: referredBy,
                directReferral: updatedDirect,
                profitShare: currentProfitShare,
                updatedAt: nowTs,
            }, { merge: true });
            trx.set(firebase_1.db.collection('referral_wallet_transactions').doc(wtxId), {
                userId: referredBy,
                walletType: 'direct_referral',
                kind: 'commission_credit',
                currency,
                amount: commissionAmount,
                status: 'completed',
                reference: wtxId,
                commissionId: commId,
                relatedUserId: subscriberUid,
                description: `Direct referral commission (${packageName})`,
                createdAt: nowTs,
            });
        }
    }
    if (referralSnap.exists) {
        const referralUpdate = {
            subscriptionStatus: 'active',
            selectedPackageId: packageId,
            selectedPackageName: packageName,
            updatedAt: nowTs,
        };
        if (credited && commissionAmount > 0) {
            const commField = currency === 'NGN'
                ? 'totalDirectCommissionNgn'
                : 'totalDirectCommissionUsd';
            referralUpdate[commField] = firebase_1.FieldValue.increment(commissionAmount);
        }
        trx.update(referralSnap.ref, referralUpdate);
    }
    return { credited, commissionAmount, referrerId: referredBy };
}
async function processProfitShareForPerformance(params) {
    const config = await getReferralConfig(firebase_1.db);
    if (!config.configured ||
        !config.enabled ||
        config.profitSharePercent === null ||
        config.profitSharePercent <= 0) {
        return { processed: 0, totalNgn: 0, totalUsd: 0 };
    }
    const ratePercent = config.profitSharePercent;
    let processed = 0;
    let totalNgn = 0;
    let totalUsd = 0;
    for (const item of params.approvedItems) {
        // Zero or negative trading days NEVER generate positive profit-share commissions.
        if (!Number.isFinite(item.impact) || item.impact <= 0) {
            continue;
        }
        const commission = (0, referralLogic_1.calculateCommissionAmount)(item.impact, ratePercent);
        if (commission <= 0) {
            continue;
        }
        const commId = `ps_${params.performanceRecordId}_${item.investmentId}`;
        const wtxId = `refps_${params.performanceRecordId}_${item.investmentId}`;
        const commRef = firebase_1.db.collection('referral_commissions').doc(commId);
        const referralRef = firebase_1.db.collection('referrals').doc(item.userId);
        const userRef = firebase_1.db.collection('users').doc(item.userId);
        const credited = await firebase_1.db.runTransaction(async (trx) => {
            const [existingCommSnap, referralSnap, userSnap] = await Promise.all([
                trx.get(commRef),
                trx.get(referralRef),
                trx.get(userRef),
            ]);
            if (existingCommSnap.exists) {
                return false;
            }
            const referrerId = String(referralSnap.data()?.referrerId ?? userSnap.data()?.referredBy ?? '').trim();
            if (!referrerId || referrerId === item.userId) {
                return false;
            }
            const referrerWalletRef = firebase_1.db.collection('referral_wallets').doc(referrerId);
            const referrerWalletSnap = await trx.get(referrerWalletRef);
            const nowTs = firebase_1.Timestamp.now();
            const baseWallet = referrerWalletSnap.exists
                ? referrerWalletSnap.data()
                : (0, referralLogic_1.buildInitialReferralWallet)(referrerId, nowTs);
            const currentDirect = (0, referralLogic_1.normalizeReferralBucket)(baseWallet.directReferral);
            const currentProfitShare = (0, referralLogic_1.normalizeReferralBucket)(baseWallet.profitShare);
            const updatedProfitShare = (0, referralLogic_1.applyWalletCredit)(currentProfitShare, item.currency, commission);
            trx.set(referrerWalletRef, {
                userId: referrerId,
                directReferral: currentDirect,
                profitShare: updatedProfitShare,
                updatedAt: nowTs,
            }, { merge: true });
            trx.set(commRef, {
                referrerId,
                referredUserId: item.userId,
                type: 'profit_share',
                entryKind: 'credit',
                status: 'credited',
                currency: item.currency,
                baseAmount: (0, helpers_1.roundMoney)(item.impact),
                ratePercent,
                commissionAmount: commission,
                sourceCollection: 'performance_records',
                sourceId: params.performanceRecordId,
                investmentId: item.investmentId,
                packageId: params.packageId,
                packageName: params.packageName,
                tradingDate: params.tradingDate,
                createdAt: nowTs,
            });
            trx.set(firebase_1.db.collection('referral_wallet_transactions').doc(wtxId), {
                userId: referrerId,
                walletType: 'profit_share',
                kind: 'commission_credit',
                currency: item.currency,
                amount: commission,
                status: 'completed',
                reference: wtxId,
                commissionId: commId,
                relatedUserId: item.userId,
                description: `Daily profit-share commission (${params.packageName})`,
                createdAt: nowTs,
            });
            if (referralSnap.exists) {
                const profitField = item.currency === 'NGN'
                    ? 'totalEligibleProfitNgn'
                    : 'totalEligibleProfitUsd';
                const commField = item.currency === 'NGN'
                    ? 'totalProfitShareCommissionNgn'
                    : 'totalProfitShareCommissionUsd';
                trx.update(referralRef, {
                    [profitField]: firebase_1.FieldValue.increment((0, helpers_1.roundMoney)(item.impact)),
                    [commField]: firebase_1.FieldValue.increment(commission),
                    updatedAt: nowTs,
                });
            }
            return true;
        });
        if (credited) {
            processed++;
            if (item.currency === 'NGN') {
                totalNgn = (0, helpers_1.roundMoney)(totalNgn + commission);
            }
            else {
                totalUsd = (0, helpers_1.roundMoney)(totalUsd + commission);
            }
        }
    }
    return { processed, totalNgn, totalUsd };
}
async function processProfitShareRevision(params) {
    const config = await getReferralConfig(firebase_1.db);
    let adjusted = 0;
    for (const item of params.revisedItems) {
        const origCommId = `ps_${params.originalRecordId}_${item.investmentId}`;
        const revCommId = `ps_rev_${params.revisionRecordId}_${item.investmentId}`;
        const revWtxId = `refpsrev_${params.revisionRecordId}_${item.investmentId}`;
        const origCommRef = firebase_1.db.collection('referral_commissions').doc(origCommId);
        const revCommRef = firebase_1.db.collection('referral_commissions').doc(revCommId);
        const referralRef = firebase_1.db.collection('referrals').doc(item.userId);
        const userRef = firebase_1.db.collection('users').doc(item.userId);
        const didAdjust = await firebase_1.db.runTransaction(async (trx) => {
            const [origCommSnap, revCommSnap, referralSnap, userSnap] = await Promise.all([
                trx.get(origCommRef),
                trx.get(revCommRef),
                trx.get(referralRef),
                trx.get(userRef),
            ]);
            if (revCommSnap.exists) {
                return false;
            }
            const referrerId = String(origCommSnap.data()?.referrerId ??
                referralSnap.data()?.referrerId ??
                userSnap.data()?.referredBy ??
                '').trim();
            if (!referrerId || referrerId === item.userId) {
                return false;
            }
            const ratePercent = origCommSnap.exists
                ? Number(origCommSnap.data()?.ratePercent ?? 0)
                : config.configured && config.enabled && config.profitSharePercent !== null
                    ? config.profitSharePercent
                    : 0;
            if (!Number.isFinite(ratePercent) || ratePercent <= 0) {
                return false;
            }
            const { delta } = (0, referralLogic_1.calculateProfitShareRevisionDelta)(item.oldImpact, item.newImpact, ratePercent);
            if (delta === 0) {
                return false;
            }
            const referrerWalletRef = firebase_1.db.collection('referral_wallets').doc(referrerId);
            const referrerWalletSnap = await trx.get(referrerWalletRef);
            const nowTs = firebase_1.Timestamp.now();
            const baseWallet = referrerWalletSnap.exists
                ? referrerWalletSnap.data()
                : (0, referralLogic_1.buildInitialReferralWallet)(referrerId, nowTs);
            const currentDirect = (0, referralLogic_1.normalizeReferralBucket)(baseWallet.directReferral);
            const currentProfitShare = (0, referralLogic_1.normalizeReferralBucket)(baseWallet.profitShare);
            let updatedProfitShare;
            let shortfall = 0;
            if (delta > 0) {
                updatedProfitShare = (0, referralLogic_1.applyWalletCredit)(currentProfitShare, item.currency, delta);
            }
            else {
                const revResult = (0, referralLogic_1.applyWalletReversal)(currentProfitShare, item.currency, Math.abs(delta));
                updatedProfitShare = revResult.bucket;
                shortfall = revResult.shortfall;
            }
            trx.set(referrerWalletRef, {
                userId: referrerId,
                directReferral: currentDirect,
                profitShare: updatedProfitShare,
                updatedAt: nowTs,
            }, { merge: true });
            const entryKind = delta > 0 ? 'adjustment' : 'reversal';
            trx.set(revCommRef, {
                referrerId,
                referredUserId: item.userId,
                type: 'profit_share',
                entryKind,
                status: delta > 0 ? 'credited' : 'reversed',
                currency: item.currency,
                baseAmount: (0, helpers_1.roundMoney)(Math.max(0, item.newImpact) - Math.max(0, item.oldImpact)),
                ratePercent,
                commissionAmount: delta,
                shortfall,
                originalCommissionId: origCommId,
                sourceCollection: 'performance_records',
                sourceId: params.revisionRecordId,
                investmentId: item.investmentId,
                packageId: params.packageId,
                packageName: params.packageName,
                tradingDate: params.tradingDate,
                createdAt: nowTs,
            });
            trx.set(firebase_1.db.collection('referral_wallet_transactions').doc(revWtxId), {
                userId: referrerId,
                walletType: 'profit_share',
                kind: delta > 0 ? 'commission_adjustment' : 'commission_reversal',
                currency: item.currency,
                amount: delta,
                status: 'completed',
                reference: revWtxId,
                commissionId: revCommId,
                originalCommissionId: origCommId,
                relatedUserId: item.userId,
                shortfall,
                description: `Profit-share revision adjustment (${params.packageName})`,
                createdAt: nowTs,
            });
            if (referralSnap.exists) {
                const eligibleDelta = (0, helpers_1.roundMoney)(Math.max(0, item.newImpact) - Math.max(0, item.oldImpact));
                const profitField = item.currency === 'NGN'
                    ? 'totalEligibleProfitNgn'
                    : 'totalEligibleProfitUsd';
                const commField = item.currency === 'NGN'
                    ? 'totalProfitShareCommissionNgn'
                    : 'totalProfitShareCommissionUsd';
                trx.update(referralRef, {
                    [profitField]: firebase_1.FieldValue.increment(eligibleDelta),
                    [commField]: firebase_1.FieldValue.increment(delta),
                    updatedAt: nowTs,
                });
            }
            return true;
        });
        if (didAdjust) {
            adjusted++;
        }
    }
    return { adjusted };
}
//# sourceMappingURL=referralService.js.map