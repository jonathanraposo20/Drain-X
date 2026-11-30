import React from 'react';
import { RiskBand } from '../../types/mlPrediction';

interface MLRiskIndicatorProps {
  riskBand: RiskBand;
}

const RISK_STYLES: Record<
  RiskBand,
  { label: string; badgeClass: string; description: string }
> = {
  URGENT: {
    label: 'URGENT (5–30 min)',
    badgeClass: 'bg-rose-950/80 text-rose-200 border-rose-600',
    description: 'Coarse advisory band: model estimates surcharge within 5–30 minutes.',
  },
  HIGH: {
    label: 'HIGH (>30–60 min)',
    badgeClass: 'bg-orange-950/80 text-orange-200 border-orange-600',
    description: 'Coarse advisory band: model estimates surcharge within 30–60 minutes.',
  },
  MODERATE: {
    label: 'MODERATE (>60–90 min)',
    badgeClass: 'bg-amber-950/80 text-amber-200 border-amber-600',
    description: 'Coarse advisory band: model estimates surcharge within 60–90 minutes.',
  },
  LOW: {
    label: 'LOW (>90–120 min)',
    badgeClass: 'bg-sky-950/80 text-sky-200 border-sky-600',
    description: 'Coarse advisory band: model estimates surcharge within 90–120 minutes.',
  },
  NO_VALID_WARNING: {
    label: 'NO VALID WARNING',
    badgeClass: 'bg-slate-800 text-slate-200 border-slate-600',
    description: 'Classifier score is below the 0.30 threshold; no positive warning issued.',
  },
  ALREADY_SURCHARGED: {
    label: 'ALREADY SURCHARGED',
    badgeClass: 'bg-red-950/90 text-red-200 border-red-500',
    description: 'Current water level meets or exceeds surface elevation (freeboard <= 0 m).',
  },
};

export const MLRiskIndicator: React.FC<MLRiskIndicatorProps> = ({ riskBand }) => {
  const style = RISK_STYLES[riskBand];
  return (
    <div className="space-y-1.5">
      <span
        className={`inline-flex items-center px-3 py-1 rounded border text-xs font-mono font-bold tracking-wider ${style.badgeClass}`}
      >
        {style.label}
      </span>
      <p className="text-xs text-slate-400">{style.description}</p>
    </div>
  );
};
