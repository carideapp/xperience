import type { AdminReferralCommission, WithdrawalType } from '../../types/admin';

export function formatWithdrawalTypeLabel(type: WithdrawalType | string): string {
  switch (type) {
    case 'direct_referral':
      return 'Direct Referral';
    case 'profit_share':
      return 'Profit Share';
    case 'capital':
      return 'Capital';
    case 'profit':
      return 'Profit';
    default:
      return type.replace(/_/g, ' ');
  }
}

export function formatCommissionTypeLabel(type: string): string {
  switch (type) {
    case 'direct_referral':
      return 'Direct Referral';
    case 'profit_share':
      return 'Profit Share';
    default:
      return type.replace(/_/g, ' ');
  }
}

export function isReferralWithdrawalType(type: string): boolean {
  return type === 'direct_referral' || type === 'profit_share';
}

export function isReversibleCommission(
  commission: Pick<AdminReferralCommission, 'entryKind' | 'status'>
): boolean {
  return commission.entryKind === 'credit' && commission.status === 'credited';
}

export function formatRateOrUnconfigured(rate: number | null | undefined): string {
  if (rate === null || rate === undefined || !Number.isFinite(rate)) {
    return 'Not configured yet';
  }
  return `${rate.toFixed(2)}%`;
}

export type ReferralConfigValidationResult =
  | {
      valid: true;
      directCommissionPercent: number;
      profitSharePercent: number;
      referralBaseUrl: string | null;
    }
  | {
      valid: false;
      error: string;
    };

export function validateReferralConfigInput(input: {
  directCommissionPercent: string;
  profitSharePercent: string;
  referralBaseUrl: string;
}): ReferralConfigValidationResult {
  const directRaw = input.directCommissionPercent.trim();
  const profitRaw = input.profitSharePercent.trim();

  if (directRaw === '' || profitRaw === '') {
    return {
      valid: false,
      error: 'Both direct referral commission % and profit share % are required.',
    };
  }

  const directCommissionPercent = Number(directRaw);
  const profitSharePercent = Number(profitRaw);

  if (
    !Number.isFinite(directCommissionPercent) ||
    directCommissionPercent < 0 ||
    directCommissionPercent > 100
  ) {
    return {
      valid: false,
      error: 'Direct referral commission % must be a number between 0 and 100.',
    };
  }

  if (
    !Number.isFinite(profitSharePercent) ||
    profitSharePercent < 0 ||
    profitSharePercent > 100
  ) {
    return {
      valid: false,
      error: 'Profit share % must be a number between 0 and 100.',
    };
  }

  let referralBaseUrl: string | null = null;
  const trimmedUrl = input.referralBaseUrl.trim();
  if (trimmedUrl.length > 0) {
    let parsed: URL;
    try {
      parsed = new URL(trimmedUrl);
    } catch {
      return {
        valid: false,
        error: 'Referral base URL must be a valid https URL.',
      };
    }
    if (parsed.protocol !== 'https:') {
      return {
        valid: false,
        error: 'Referral base URL must use the https protocol.',
      };
    }
    referralBaseUrl = trimmedUrl.replace(/\/$/, '');
  }

  return {
    valid: true,
    directCommissionPercent,
    profitSharePercent,
    referralBaseUrl,
  };
}
