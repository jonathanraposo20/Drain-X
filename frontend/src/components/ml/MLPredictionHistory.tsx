import React from 'react';
import { History, Trash2 } from 'lucide-react';
import { MLPredictionHistoryEntry } from '../../types/mlPrediction';

interface MLPredictionHistoryProps {
  entries: MLPredictionHistoryEntry[];
  onClearHistory: () => void;
}

export const MLPredictionHistory: React.FC<MLPredictionHistoryProps> = ({
  entries,
  onClearHistory,
}) => {
  return (
    <section
      aria-label="Session Prediction History"
      className="bg-slate-900/90 border border-slate-800 rounded-lg p-5 shadow-lg"
    >
      <div className="flex items-center justify-between mb-3">
        <h3 className="text-sm font-mono font-bold text-slate-200 uppercase tracking-wider flex items-center gap-2">
          <History className="w-4 h-4 text-cyan-400" />
          <span>Session Prediction History ({entries.length})</span>
        </h3>
        {entries.length > 0 && (
          <button
            type="button"
            onClick={onClearHistory}
            className="flex items-center gap-1.5 px-2.5 py-1 rounded text-xs font-mono bg-slate-800 hover:bg-slate-700 text-slate-300 border border-slate-700 transition-colors"
          >
            <Trash2 className="w-3.5 h-3.5" />
            <span>Clear History</span>
          </button>
        )}
      </div>

      {entries.length === 0 ? (
        <p className="text-xs font-mono text-slate-500 py-3">
          No predictions generated in this session yet. History is stored in browser session memory only.
        </p>
      ) : (
        <div className="overflow-x-auto">
          <table className="w-full text-left text-xs font-mono border-collapse">
            <thead>
              <tr className="border-b border-slate-800 text-slate-400 text-[11px] uppercase">
                <th className="py-2 pr-3">Scenario</th>
                <th className="py-2 pr-3">Node</th>
                <th className="py-2 pr-3">TTF Estimate</th>
                <th className="py-2 pr-3">Risk Band</th>
                <th className="py-2">Time Generated</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-800/70">
              {entries.map((entry) => (
                <tr key={entry.id} className="text-slate-200">
                  <td className="py-2 pr-3">{entry.scenario_label}</td>
                  <td className="py-2 pr-3">
                    Node {entry.node_id}
                    {entry.node_reliability_status === 'ADVISORY_ONLY' && (
                      <span className="ml-1.5 text-[10px] text-amber-400">(Advisory-Only)</span>
                    )}
                  </td>
                  <td className="py-2 pr-3">
                    {entry.ttf_minutes !== null ? `~${entry.ttf_minutes.toFixed(1)} min` : 'N/A'}
                  </td>
                  <td className="py-2 pr-3">{entry.risk_band}</td>
                  <td className="py-2 text-slate-400">
                    {new Date(entry.generated_at_utc).toLocaleTimeString()}
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </section>
  );
};
