import React from 'react';
import { FlaskConical, AlertTriangle } from 'lucide-react';
import { MLMetadataResponse } from '../../types/mlPrediction';
import { EXPERIMENTAL_DISCLAIMER_TEXT } from './mlPresets';

interface MLModelInformationProps {
  metadata: MLMetadataResponse | null;
}

export const MLModelInformation: React.FC<MLModelInformationProps> = ({ metadata }) => {
  const modelName = metadata?.model_name ?? 'DRAIN-X ML Flood Predictor';
  const modelVersion = metadata?.model_version ?? 'Unavailable (metadata offline)';
  const horizon = metadata?.prediction_horizon_minutes ?? 120;
  const dataset = metadata?.dataset ?? 'UrbanFloodBench Model_01';
  const disclaimer = metadata?.disclaimer ?? EXPERIMENTAL_DISCLAIMER_TEXT;

  return (
    <section
      aria-label="Model Information"
      className="bg-slate-900/90 border border-slate-800 rounded-lg p-5 shadow-lg"
    >
      <div className="flex flex-col lg:flex-row lg:items-center lg:justify-between gap-4 mb-4">
        <div className="flex items-start gap-3">
          <div className="p-2.5 rounded-lg bg-violet-950/60 border border-violet-700/60 text-violet-300">
            <FlaskConical className="w-5 h-5" />
          </div>
          <div>
            <div className="flex flex-wrap items-center gap-2">
              <h2 className="text-lg font-bold text-slate-100 font-mono tracking-wide">
                {modelName}
              </h2>
              <span className="px-2 py-0.5 text-[11px] font-mono font-bold rounded bg-amber-950/70 text-amber-300 border border-amber-700/70 uppercase">
                Experimental
              </span>
            </div>
            <p className="text-xs text-slate-400 mt-1">
              Isolated Phase 5.5 Time-to-Surcharge (TTF) Predictor — separate from the DRAIN-X physics TTC engine and actuator control.
            </p>
          </div>
        </div>

        <div className="grid grid-cols-2 sm:grid-cols-4 gap-2.5 text-xs font-mono">
          <div className="bg-slate-950/80 border border-slate-800 rounded px-3 py-2">
            <div className="text-[10px] text-slate-500 uppercase">Status</div>
            <div className="text-amber-300 font-semibold">Experimental</div>
          </div>
          <div className="bg-slate-950/80 border border-slate-800 rounded px-3 py-2">
            <div className="text-[10px] text-slate-500 uppercase">Horizon</div>
            <div className="text-slate-200 font-semibold">{horizon} minutes</div>
          </div>
          <div className="bg-slate-950/80 border border-slate-800 rounded px-3 py-2">
            <div className="text-[10px] text-slate-500 uppercase">Dataset</div>
            <div className="text-slate-200 font-semibold">{dataset}</div>
          </div>
          <div className="bg-slate-950/80 border border-slate-800 rounded px-3 py-2">
            <div className="text-[10px] text-slate-500 uppercase">Version</div>
            <div className="text-violet-300 font-semibold">{modelVersion}</div>
          </div>
        </div>
      </div>

      <div
        role="alert"
        className="flex items-start gap-2.5 p-3 rounded-md bg-amber-950/40 border border-amber-700/60 text-amber-200 text-xs"
      >
        <AlertTriangle className="w-4 h-4 text-amber-400 shrink-0 mt-0.5" />
        <p className="leading-relaxed">{disclaimer}</p>
      </div>
    </section>
  );
};
