import React from 'react';
import { CloudRain, Sliders } from 'lucide-react';
import { MLRainfallPreset, ScenarioPresetId } from '../../types/mlPrediction';

interface MLScenarioSelectorProps {
  selectedScenario: ScenarioPresetId;
  selectedNodeId: number;
  presets: MLRainfallPreset[];
  onSelectScenario: (scenarioId: ScenarioPresetId) => void;
}

export const MLScenarioSelector: React.FC<MLScenarioSelectorProps> = ({
  selectedScenario,
  selectedNodeId,
  presets,
  onSelectScenario,
}) => {
  const activePreset = presets.find((p) => p.id === selectedScenario);

  return (
    <section
      aria-label="Scenario Selection"
      className="bg-slate-900/90 border border-slate-800 rounded-lg p-4 shadow-md"
    >
      <div className="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-2 mb-3">
        <h3 className="text-sm font-mono font-bold text-slate-200 uppercase tracking-wider flex items-center gap-2">
          <CloudRain className="w-4 h-4 text-cyan-400" />
          <span>Rainfall Scenario Presets (Editable)</span>
        </h3>
        <span className="text-[11px] font-mono text-slate-400">
          Derived from Model_01 training partition only
        </span>
      </div>

      <div className="grid grid-cols-2 lg:grid-cols-4 gap-2.5">
        <button
          type="button"
          onClick={() => onSelectScenario('MANUAL')}
          className={`px-3 py-2.5 rounded-md border text-left transition-colors ${
            selectedScenario === 'MANUAL'
              ? 'bg-cyan-950/70 border-cyan-500 text-cyan-200'
              : 'bg-slate-950/70 border-slate-800 text-slate-300 hover:border-slate-700'
          }`}
        >
          <div className="flex items-center gap-1.5 font-mono text-xs font-bold">
            <Sliders className="w-3.5 h-3.5" />
            <span>Manual Input</span>
          </div>
          <div className="text-[11px] text-slate-400 mt-1">
            Custom 24-step rainfall (mm)
          </div>
        </button>

        {presets.map((preset) => (
          <button
            key={preset.id}
            type="button"
            onClick={() => onSelectScenario(preset.id)}
            className={`px-3 py-2.5 rounded-md border text-left transition-colors ${
              selectedScenario === preset.id
                ? 'bg-violet-950/70 border-violet-500 text-violet-200'
                : 'bg-slate-950/70 border-slate-800 text-slate-300 hover:border-slate-700'
            }`}
          >
            <div className="font-mono text-xs font-bold">{preset.label}</div>
            <div className="text-[11px] text-slate-400 mt-1">
              {preset.total_120m_mm.toFixed(1)} mm / 120m &bull; Peak {preset.peak_intensity_mm_hr.toFixed(1)} mm/hr
            </div>
          </button>
        ))}
      </div>

      {activePreset && (
        <div className="mt-3 text-[11px] font-mono text-slate-400 bg-slate-950/60 border border-slate-800/80 rounded px-3 py-2">
          <span className="text-violet-300 font-semibold">Source:</span>{' '}
          {activePreset.source_event_id} ({activePreset.source_partition} partition, Node {selectedNodeId}) — {activePreset.rationale} Selecting a preset replaces current inputs; all fields remain editable.
        </div>
      )}
    </section>
  );
};
