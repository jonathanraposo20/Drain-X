import React from 'react';
import { AlertCircle, ShieldAlert, Info } from 'lucide-react';
import { MLPredictResponse } from '../../types/mlPrediction';
import { MLRiskIndicator } from './MLRiskIndicator';

interface MLPredictionResultProps {
  result: MLPredictResponse | null;
  isLoading: boolean;
  error: string | null;
}

export const MLPredictionResult: React.FC<MLPredictionResultProps> = ({
  result,
  isLoading,
  error,
}) => {
  return (
    <section
      aria-label="Prediction Result"
      className="bg-slate-900/90 border border-slate-800 rounded-lg p-5 shadow-lg space-y-4"
    >
      <div className="flex items-center justify-between border-b border-slate-800 pb-3">
        <h3 className="text-sm font-mono font-bold text-slate-200 uppercase tracking-wider">
          Experimental Prediction Output
        </h3>
        {result && (
          <span className="text-[11px] font-mono text-slate-400">
            ID: {result.prediction_id}
          </span>
        )}
      </div>

      {isLoading && (
        <div
          role="status"
          className="p-6 text-center text-xs font-mono text-cyan-300 bg-slate-950/60 border border-slate-800 rounded animate-pulse"
        >
          Running isolated Phase 5.5 ML inference...
        </div>
      )}

      {!isLoading && error && (
        <div
          role="alert"
          className="p-4 rounded bg-rose-950/50 border border-rose-700 text-rose-200 text-xs flex items-start gap-2.5"
        >
          <AlertCircle className="w-4 h-4 text-rose-400 shrink-0 mt-0.5" />
          <div>
            <div className="font-mono font-bold uppercase mb-1">Prediction Failed</div>
            <p>{error}</p>
          </div>
        </div>
      )}

      {!isLoading && !error && !result && (
        <div className="p-6 text-center text-xs font-mono text-slate-400 bg-slate-950/50 border border-slate-800/80 rounded">
          Select a node, configure or edit the scenario inputs, and submit to generate an advisory ML estimate.
        </div>
      )}

      {!isLoading && !error && result && (
        <div className="space-y-4">
          {result.node_reliability_status === 'ADVISORY_ONLY' && (
            <div
              role="alert"
              className="p-3 rounded bg-amber-950/60 border border-amber-600 text-amber-200 text-xs flex items-start gap-2.5"
            >
              <ShieldAlert className="w-4 h-4 text-amber-400 shrink-0 mt-0.5" />
              <div>
                <div className="font-mono font-bold uppercase">
                  Node {result.node_id} — Advisory-Only Status
                </div>
                <p className="mt-0.5">{result.node_reliability_note}</p>
              </div>
            </div>
          )}

          <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
            <div className="bg-slate-950/80 border border-slate-800 rounded p-4">
              <div className="text-[11px] font-mono text-slate-400 uppercase mb-2">
                Coarse Risk Band
              </div>
              <MLRiskIndicator riskBand={result.risk_band} />
            </div>

            <div className="bg-slate-950/80 border border-slate-800 rounded p-4">
              <div className="text-[11px] font-mono text-slate-400 uppercase mb-1">
                Advisory TTF Estimate
              </div>
              <div className="text-2xl font-mono font-bold text-slate-100">
                {result.ttf_minutes !== null
                  ? `~${result.ttf_minutes.toFixed(1)} min`
                  : 'N/A'}
              </div>
              <p className="text-[11px] text-slate-400 mt-1">
                {result.ttf_minutes !== null
                  ? 'Indicative clipped [5, 120] min estimate (not a guaranteed countdown).'
                  : 'No valid positive TTF estimate for this state.'}
              </p>
            </div>

            <div className="bg-slate-950/80 border border-slate-800 rounded p-4">
              <div className="text-[11px] font-mono text-slate-400 uppercase mb-1">
                Uncalibrated Classifier Score
              </div>
              <div className="text-2xl font-mono font-bold text-violet-300">
                {result.advisory_classifier_score.toFixed(4)}
              </div>
              <p className="text-[11px] text-slate-400 mt-1">
                Threshold: {result.classifier_threshold.toFixed(2)} (k={result.temporal_persistence_k}) &bull; Not a calibrated probability.
              </p>
            </div>
          </div>

          <div className="grid grid-cols-2 sm:grid-cols-4 gap-2.5 text-xs font-mono">
            <div className="bg-slate-950/60 border border-slate-800/80 rounded px-3 py-2">
              <span className="text-slate-500 block text-[10px]">NODE</span>
              <span className="text-slate-200">
                Node {result.node_id} ({result.node_reliability_status})
              </span>
            </div>
            <div className="bg-slate-950/60 border border-slate-800/80 rounded px-3 py-2">
              <span className="text-slate-500 block text-[10px]">STATUS</span>
              <span className="text-slate-200">{result.experimental_status}</span>
            </div>
            <div className="bg-slate-950/60 border border-slate-800/80 rounded px-3 py-2">
              <span className="text-slate-500 block text-[10px]">CLASSIFIER</span>
              <span className="text-slate-200">{result.classifier_config}</span>
            </div>
            <div className="bg-slate-950/60 border border-slate-800/80 rounded px-3 py-2">
              <span className="text-slate-500 block text-[10px]">REGRESSOR</span>
              <span className="text-slate-200">{result.regressor_config}</span>
            </div>
          </div>

          <div className="bg-slate-950/60 border border-slate-800 rounded p-3 text-xs text-slate-300 space-y-1.5">
            <div className="flex items-center gap-1.5 font-mono font-semibold text-slate-200">
              <Info className="w-3.5 h-3.5 text-cyan-400" />
              <span>Model Limitations</span>
            </div>
            <ul className="list-disc list-inside text-[11px] text-slate-400 space-y-0.5">
              {result.limitations.map((lim) => (
                <li key={lim}>{lim}</li>
              ))}
            </ul>
          </div>
        </div>
      )}
    </section>
  );
};
