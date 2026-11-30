import React, { useState } from 'react';
import { Play, RotateCcw, ShieldAlert, ChevronDown, ChevronUp, Zap } from 'lucide-react';
import { MLNodeMetadata } from '../../types/mlPrediction';

interface MLInputFormProps {
  nodes: MLNodeMetadata[];
  selectedNodeId: number;
  onChangeNodeId: (nodeId: number) => void;
  rainfallSteps: number[];
  onChangeRainfallStep: (index: number, value: number) => void;
  onApplyUniformRainfallIntensity: (intensityMmHr: number) => void;
  waterLevelSteps: number[];
  onChangeWaterLevelStep: (index: number, value: number) => void;
  onApplyDepthAboveInvert: (depthM: number) => void;
  outgoingFlowSteps: number[];
  onChangeOutgoingFlowStep: (index: number, value: number) => void;
  incomingFlowSteps: number[];
  onChangeIncomingFlowStep: (index: number, value: number) => void;
  validationError: string | null;
  isSubmitting: boolean;
  onSubmit: (e: React.FormEvent) => void;
  onReset: () => void;
}

const WL_LABELS = ['t-30m', 't-25m', 't-20m', 't-15m', 't-10m', 't-5m', 't (Now)'];

export const MLInputForm: React.FC<MLInputFormProps> = ({
  nodes,
  selectedNodeId,
  onChangeNodeId,
  rainfallSteps,
  onChangeRainfallStep,
  onApplyUniformRainfallIntensity,
  waterLevelSteps,
  onChangeWaterLevelStep,
  onApplyDepthAboveInvert,
  outgoingFlowSteps,
  onChangeOutgoingFlowStep,
  incomingFlowSteps,
  onChangeIncomingFlowStep,
  validationError,
  isSubmitting,
  onSubmit,
  onReset,
}) => {
  const [rainExpanded, setRainExpanded] = useState<boolean>(true);
  const [quickIntensity, setQuickIntensity] = useState<string>('25');
  const [quickFillError, setQuickFillError] = useState<string | null>(null);
  const [quickDepth, setQuickDepth] = useState<string>('0.30');

  const activeNode = nodes.find((n) => n.node_id === selectedNodeId) ?? nodes[0];
  const isStartNode = activeNode?.is_start_node ?? false;
  const totalRainMm = rainfallSteps.reduce((acc, v) => acc + (Number.isFinite(v) ? v : 0), 0);
  const peakRainMm = Math.max(...rainfallSteps.map((v) => (Number.isFinite(v) ? v : 0)));
  const avgIntensityMmHr = rainfallSteps.length > 0 ? (totalRainMm / rainfallSteps.length) * 12 : 0;

  return (
    <form
      noValidate
      onSubmit={onSubmit}
      className="bg-slate-900/90 border border-slate-800 rounded-lg p-5 shadow-lg space-y-5"
    >
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2 border-b border-slate-800 pb-3">
        <div>
          <h3 className="text-sm font-mono font-bold text-slate-200 uppercase tracking-wider">
            Raw Scenario Time-Series Inputs (SI Units)
          </h3>
          <p className="text-xs text-slate-400 mt-0.5">
            Sampling interval: 5 minutes &bull; Rainfall: mm per 5 min &bull; Water level: metres elevation &bull; Flow: litres/second.
          </p>
        </div>
        <button
          type="button"
          onClick={onReset}
          disabled={isSubmitting}
          className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded text-xs font-mono bg-slate-800 hover:bg-slate-700 text-slate-200 border border-slate-700 disabled:opacity-50"
        >
          <RotateCcw className="w-3.5 h-3.5" />
          <span>Reset Inputs</span>
        </button>
      </div>

      {/* Node Selection */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        <div>
          <label
            htmlFor="ml-node-select"
            className="block text-xs font-mono font-semibold text-slate-300 mb-1.5"
          >
            1D Manhole Node ID
          </label>
          <select
            id="ml-node-select"
            value={selectedNodeId}
            onChange={(e) => onChangeNodeId(Number(e.target.value))}
            className="w-full bg-slate-950 border border-slate-700 rounded px-3 py-2 text-xs font-mono text-slate-100 focus:outline-none focus:border-cyan-500"
          >
            {nodes.map((n) => (
              <option key={n.node_id} value={n.node_id}>
                Node {n.node_id} — {n.node_role === 'START_NODE' ? 'Start Node' : 'Junction'}{' '}
                {n.reliability_status === 'ADVISORY_ONLY' ? '(ADVISORY-ONLY)' : '(Normal Eval)'}
              </option>
            ))}
          </select>
        </div>

        {activeNode && (
          <div className="bg-slate-950/70 border border-slate-800 rounded p-3 text-xs font-mono grid grid-cols-3 gap-2">
            <div>
              <span className="text-slate-500 block text-[10px]">INVERT ELEV</span>
              <span className="text-slate-200">{activeNode.invert_elevation_m.toFixed(2)} m</span>
            </div>
            <div>
              <span className="text-slate-500 block text-[10px]">SURFACE ELEV</span>
              <span className="text-slate-200">{activeNode.surface_elevation_m.toFixed(2)} m</span>
            </div>
            <div>
              <span className="text-slate-500 block text-[10px]">DEPTH</span>
              <span className="text-slate-200">{activeNode.node_depth_m.toFixed(2)} m</span>
            </div>
          </div>
        )}
      </div>

      {activeNode?.reliability_status === 'ADVISORY_ONLY' && (
        <div
          role="alert"
          className="flex items-start gap-2.5 p-3 rounded bg-amber-950/50 border border-amber-600/80 text-amber-200 text-xs"
        >
          <ShieldAlert className="w-4 h-4 text-amber-400 shrink-0 mt-0.5" />
          <span>
            <strong>Node {activeNode.node_id} Advisory-Only Warning:</strong> {activeNode.reliability_note}
          </span>
        </div>
      )}

      {/* 24-step Rainfall Input + Quick-Fill Helper */}
      <div className="space-y-3 border border-slate-800/80 rounded-md p-3.5 bg-slate-950/40">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <div>
            <span className="text-xs font-mono font-semibold text-slate-300">
              24-Step Rainfall History (5-min increments in <span className="text-cyan-300">mm</span>, 120 min total)
            </span>
            <div className="text-[11px] font-mono text-slate-400 mt-0.5">
              Total: <strong className="text-slate-200">{totalRainMm.toFixed(2)} mm</strong> &bull; Peak 5-min:{' '}
              <strong className="text-slate-200">{peakRainMm.toFixed(2)} mm</strong> ({(peakRainMm * 12).toFixed(1)} mm/hr) &bull; Avg:{' '}
              <strong className="text-slate-200">{avgIntensityMmHr.toFixed(1)} mm/hr</strong>
            </div>
          </div>

          <button
            type="button"
            aria-expanded={rainExpanded}
            onClick={() => setRainExpanded((prev) => !prev)}
            className="inline-flex items-center gap-1.5 px-2.5 py-1 rounded text-[11px] font-mono bg-slate-800 hover:bg-slate-700 text-slate-200 border border-slate-700"
          >
            {rainExpanded ? <ChevronUp className="w-3.5 h-3.5" /> : <ChevronDown className="w-3.5 h-3.5" />}
            <span>{rainExpanded ? 'Hide 24-Step Editor' : 'Show 24-Step Editor'}</span>
          </button>
        </div>

        {/* Rainfall Intensity Quick-Fill */}
        <div className="flex flex-wrap items-center gap-2 pt-1 border-t border-slate-800/70">
          <label
            htmlFor="quick-rain-intensity"
            className="text-[11px] font-mono text-slate-400"
          >
            Quick-Fill Intensity (mm/hr):
          </label>
          <input
            id="quick-rain-intensity"
            type="number"
            min="0"
            max="6000"
            step="1"
            value={quickIntensity}
            onChange={(e) => setQuickIntensity(e.target.value)}
            className="w-24 bg-slate-950 border border-slate-700 rounded px-2 py-1 text-xs font-mono text-slate-100 focus:outline-none focus:border-cyan-500"
          />
          <button
            type="button"
            onClick={() => {
              const parsed = parseFloat(quickIntensity);
              if (!Number.isFinite(parsed) || parsed < 0 || parsed > 6000) {
                setQuickFillError('Quick-fill intensity must be between 0 and 6000 mm/hr.');
                return;
              }
              setQuickFillError(null);
              onApplyUniformRainfallIntensity(parsed);
            }}
            className="inline-flex items-center gap-1 px-2.5 py-1 rounded text-[11px] font-mono bg-cyan-950/70 hover:bg-cyan-900/70 text-cyan-200 border border-cyan-700/80"
          >
            <Zap className="w-3 h-3" />
            <span>Apply Uniform Intensity to All 24 Steps</span>
          </button>
          {quickFillError && (
            <span role="alert" className="text-[11px] font-mono text-rose-300">
              {quickFillError}
            </span>
          )}
        </div>

        {rainExpanded && (
          <div className="grid grid-cols-4 sm:grid-cols-6 md:grid-cols-8 lg:grid-cols-12 gap-1.5 pt-1">
            {rainfallSteps.map((val, idx) => (
              <div key={idx} className="flex flex-col">
                <label
                  htmlFor={`rain-step-${idx}`}
                  className="text-[10px] font-mono text-slate-500 mb-0.5"
                >
                  {idx === 23 ? 't (Now)' : `t-${(23 - idx) * 5}m`}
                </label>
                <input
                  id={`rain-step-${idx}`}
                  type="number"
                  step="0.01"
                  min="0"
                  max="500"
                  value={Number.isNaN(val) ? '' : val}
                  onChange={(e) => onChangeRainfallStep(idx, parseFloat(e.target.value))}
                  className="bg-slate-950 border border-slate-700 rounded px-1.5 py-1 text-xs font-mono text-slate-100 focus:outline-none focus:border-cyan-500"
                />
              </div>
            ))}
          </div>
        )}
      </div>

      {/* 7-step Water Level & Flow History + Depth-Above-Invert Helper */}
      <div className="space-y-3">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <div className="text-xs font-mono font-semibold text-slate-300">
            Recent 30-Minute Hydraulic History (7 consecutive 5-min steps)
          </div>
          {activeNode && (
            <div className="flex flex-wrap items-center gap-2">
              <label
                htmlFor="quick-depth-invert"
                className="text-[11px] font-mono text-slate-400"
              >
                Depth Above Invert (m):
              </label>
              <input
                id="quick-depth-invert"
                type="number"
                step="0.05"
                min="0"
                max={activeNode.node_depth_m + 1}
                value={quickDepth}
                onChange={(e) => setQuickDepth(e.target.value)}
                className="w-20 bg-slate-950 border border-slate-700 rounded px-2 py-1 text-xs font-mono text-slate-100 focus:outline-none focus:border-cyan-500"
              />
              <button
                type="button"
                onClick={() => {
                  const parsed = parseFloat(quickDepth);
                  if (Number.isFinite(parsed)) {
                    onApplyDepthAboveInvert(parsed);
                  }
                }}
                className="px-2.5 py-1 rounded text-[11px] font-mono bg-slate-800 hover:bg-slate-700 text-slate-200 border border-slate-700"
              >
                Apply Depth to 7 Steps
              </button>
            </div>
          )}
        </div>

        <div className="overflow-x-auto">
          <table className="w-full text-xs font-mono border-collapse">
            <thead>
              <tr className="text-slate-400 text-[10px] uppercase border-b border-slate-800">
                <th className="py-1.5 pr-3 text-left">Metric (Unit)</th>
                {WL_LABELS.map((lbl) => (
                  <th key={lbl} className="py-1.5 px-1 text-left">
                    {lbl}
                  </th>
                ))}
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-800/60">
              <tr>
                <td className="py-2 pr-3 text-slate-300 whitespace-nowrap">
                  Water Level (<span className="text-cyan-300">m</span>)
                  {activeNode && (
                    <span className="block text-[10px] text-slate-500">
                      Invert {activeNode.invert_elevation_m.toFixed(2)}m &ndash; Surface {activeNode.surface_elevation_m.toFixed(2)}m
                    </span>
                  )}
                </td>
                {waterLevelSteps.map((val, idx) => {
                  const depth = activeNode && Number.isFinite(val)
                    ? val - activeNode.invert_elevation_m
                    : null;
                  return (
                    <td key={idx} className="py-1.5 px-1">
                      <input
                        aria-label={`Water Level ${WL_LABELS[idx]} (m)`}
                        type="number"
                        step="0.01"
                        value={Number.isNaN(val) ? '' : val}
                        onChange={(e) => onChangeWaterLevelStep(idx, parseFloat(e.target.value))}
                        className="w-20 bg-slate-950 border border-slate-700 rounded px-1.5 py-1 text-xs text-slate-100 focus:outline-none focus:border-cyan-500"
                      />
                      {depth !== null && (
                        <span className="block text-[10px] text-slate-500 mt-0.5">
                          +{depth.toFixed(2)}m
                        </span>
                      )}
                    </td>
                  );
                })}
              </tr>
              <tr>
                <td className="py-2 pr-3 text-slate-300 whitespace-nowrap">
                  Outgoing Flow (<span className="text-cyan-300">L/s</span>)
                </td>
                {outgoingFlowSteps.map((val, idx) => (
                  <td key={idx} className="py-1.5 px-1">
                    <input
                      aria-label={`Outgoing Flow ${WL_LABELS[idx]} (L/s)`}
                      type="number"
                      step="0.1"
                      value={Number.isNaN(val) ? '' : val}
                      onChange={(e) => onChangeOutgoingFlowStep(idx, parseFloat(e.target.value))}
                      className="w-20 bg-slate-950 border border-slate-700 rounded px-1.5 py-1 text-xs text-slate-100 focus:outline-none focus:border-cyan-500"
                    />
                  </td>
                ))}
              </tr>
              {!isStartNode && (
                <tr>
                  <td className="py-2 pr-3 text-slate-300 whitespace-nowrap">
                    Incoming Flow (<span className="text-cyan-300">L/s</span>)
                  </td>
                  {incomingFlowSteps.map((val, idx) => (
                    <td key={idx} className="py-1.5 px-1">
                      <input
                        aria-label={`Incoming Flow ${WL_LABELS[idx]} (L/s)`}
                        type="number"
                        step="0.1"
                        value={Number.isNaN(val) ? '' : val}
                        onChange={(e) => onChangeIncomingFlowStep(idx, parseFloat(e.target.value))}
                        className="w-20 bg-slate-950 border border-slate-700 rounded px-1.5 py-1 text-xs text-slate-100 focus:outline-none focus:border-cyan-500"
                      />
                    </td>
                  ))}
                </tr>
              )}
            </tbody>
          </table>
        </div>
        {isStartNode && (
          <p className="text-[11px] font-mono text-slate-400">
            Node {selectedNodeId} is a Start node (0 incoming 1D pipes); incoming pipe flow is structurally 0.0 L/s.
          </p>
        )}
      </div>

      {validationError && (
        <div
          role="alert"
          className="p-3 rounded bg-rose-950/60 border border-rose-700 text-rose-200 text-xs font-mono"
        >
          {validationError}
        </div>
      )}

      <div className="flex justify-end">
        <button
          type="submit"
          disabled={isSubmitting}
          className="inline-flex items-center gap-2 px-5 py-2.5 rounded-md bg-violet-700 hover:bg-violet-600 disabled:bg-slate-700 disabled:cursor-not-allowed text-white font-mono text-xs font-bold uppercase tracking-wider transition-colors shadow-md"
        >
          <Play className="w-3.5 h-3.5" />
          <span>{isSubmitting ? 'Running Inference...' : 'Run Experimental ML Prediction'}</span>
        </button>
      </div>
    </form>
  );
};
