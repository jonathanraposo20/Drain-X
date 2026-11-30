import React, { useEffect, useRef, useState } from 'react';
import { AlertTriangle } from 'lucide-react';
import { mlPredictionService, validateMLPredictRequest } from '../api/mlPredictionService';
import {
  MLMetadataResponse,
  MLPredictRequest,
  MLPredictResponse,
  MLPredictionHistoryEntry,
  MLRainfallPreset,
  ScenarioPresetId,
} from '../types/mlPrediction';
import { MLModelInformation } from '../components/ml/MLModelInformation';
import { MLScenarioSelector } from '../components/ml/MLScenarioSelector';
import { MLInputForm } from '../components/ml/MLInputForm';
import { MLInputCharts } from '../components/ml/MLInputCharts';
import { MLPredictionResult } from '../components/ml/MLPredictionResult';
import { MLPredictionHistory } from '../components/ml/MLPredictionHistory';
import {
  DEFAULT_RAINFALL_PRESETS,
  DEFAULT_SUPPORTED_NODES,
} from '../components/ml/mlPresets';

function defaultWaterLevelsForNode(nodeId: number, nodes = DEFAULT_SUPPORTED_NODES): number[] {
  const node = nodes.find((n) => n.node_id === nodeId) ?? nodes[0];
  const inv = node.invert_elevation_m;
  return [
    Number((inv + 0.15).toFixed(3)),
    Number((inv + 0.18).toFixed(3)),
    Number((inv + 0.22).toFixed(3)),
    Number((inv + 0.27).toFixed(3)),
    Number((inv + 0.33).toFixed(3)),
    Number((inv + 0.40).toFixed(3)),
    Number((inv + 0.48).toFixed(3)),
  ];
}

const DEFAULT_OUT_FLOW = [8.0, 10.0, 12.5, 15.0, 18.0, 21.0, 24.5];
const DEFAULT_IN_FLOW = [10.0, 12.5, 15.5, 19.0, 23.0, 27.5, 32.0];

function resolveHydraulicsForPreset(
  preset: MLRainfallPreset | undefined,
  nodeId: number,
  nodes = DEFAULT_SUPPORTED_NODES
) {
  const nodeProfile = preset?.node_hydraulics?.[nodeId];
  if (nodeProfile) {
    return {
      waterLevel: [...nodeProfile.water_level_history_m],
      outgoingFlow: [...nodeProfile.outgoing_flow_history_lps],
      incomingFlow: nodeProfile.incoming_flow_history_lps
        ? [...nodeProfile.incoming_flow_history_lps]
        : [...DEFAULT_IN_FLOW],
    };
  }
  return {
    waterLevel: defaultWaterLevelsForNode(nodeId, nodes),
    outgoingFlow: [...DEFAULT_OUT_FLOW],
    incomingFlow: [...DEFAULT_IN_FLOW],
  };
}

export const MLPredictor: React.FC = () => {
  const [metadata, setMetadata] = useState<MLMetadataResponse | null>(null);
  const [metadataWarning, setMetadataWarning] = useState<string | null>(null);
  const [selectedScenario, setSelectedScenario] = useState<ScenarioPresetId>('MODERATE_RAIN');
  const [selectedNodeId, setSelectedNodeId] = useState<number>(2);

  const initialPreset = DEFAULT_RAINFALL_PRESETS[1];
  const initialHyd = resolveHydraulicsForPreset(initialPreset, 2);

  const [rainfallSteps, setRainfallSteps] = useState<number[]>(
    () => [...initialPreset.rainfall_history_mm]
  );
  const [waterLevelSteps, setWaterLevelSteps] = useState<number[]>(() => initialHyd.waterLevel);
  const [outgoingFlowSteps, setOutgoingFlowSteps] = useState<number[]>(() => initialHyd.outgoingFlow);
  const [incomingFlowSteps, setIncomingFlowSteps] = useState<number[]>(() => initialHyd.incomingFlow);

  const [validationError, setValidationError] = useState<string | null>(null);
  const [apiError, setApiError] = useState<string | null>(null);
  const [isSubmitting, setIsSubmitting] = useState<boolean>(false);
  const [result, setResult] = useState<MLPredictResponse | null>(null);
  const [history, setHistory] = useState<MLPredictionHistoryEntry[]>([]);

  const inFlightRef = useRef<boolean>(false);

  const nodes = metadata?.supported_nodes ?? DEFAULT_SUPPORTED_NODES;
  const presets = metadata?.rainfall_presets ?? DEFAULT_RAINFALL_PRESETS;
  const activeNode = nodes.find((n) => n.node_id === selectedNodeId) ?? nodes[0];

  useEffect(() => {
    let active = true;
    mlPredictionService
      .getMetadata()
      .then((meta) => {
        if (active) {
          setMetadata(meta);
          setMetadataWarning(null);
        }
      })
      .catch(() => {
        if (active) {
          setMetadataWarning(
            'Unable to reach /api/v1/ml/metadata; displaying cached Phase 5.5 configuration and training-derived presets.'
          );
        }
      });
    return () => {
      active = false;
    };
  }, []);

  const applyPresetState = (
    preset: MLRainfallPreset,
    nodeId: number,
    nodeList = nodes
  ) => {
    const hyd = resolveHydraulicsForPreset(preset, nodeId, nodeList);
    setRainfallSteps([...preset.rainfall_history_mm]);
    setWaterLevelSteps(hyd.waterLevel);
    setOutgoingFlowSteps(hyd.outgoingFlow);
    setIncomingFlowSteps(hyd.incomingFlow);
  };

  const handleSelectScenario = (scenarioId: ScenarioPresetId) => {
    setSelectedScenario(scenarioId);
    setValidationError(null);
    if (scenarioId === 'MANUAL') {
      return;
    }
    const preset = presets.find((p) => p.id === scenarioId);
    if (preset) {
      applyPresetState(preset, selectedNodeId, nodes);
    }
  };

  const handleChangeNodeId = (nodeId: number) => {
    setSelectedNodeId(nodeId);
    setValidationError(null);
    if (selectedScenario !== 'MANUAL') {
      const preset = presets.find((p) => p.id === selectedScenario);
      if (preset) {
        applyPresetState(preset, nodeId, nodes);
        return;
      }
    }
    setWaterLevelSteps(defaultWaterLevelsForNode(nodeId, nodes));
  };

  const handleReset = () => {
    setSelectedScenario('MODERATE_RAIN');
    setSelectedNodeId(2);
    const modPreset = presets[1] ?? DEFAULT_RAINFALL_PRESETS[1];
    applyPresetState(modPreset, 2, nodes);
    setValidationError(null);
    setApiError(null);
    setResult(null);
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (inFlightRef.current || isSubmitting) {
      return;
    }

    const isStart = activeNode?.is_start_node ?? false;
    const presetLabel =
      selectedScenario === 'MANUAL'
        ? 'Manual Input'
        : presets.find((p) => p.id === selectedScenario)?.label ?? 'Manual Input';

    const payload: MLPredictRequest = {
      node_id: selectedNodeId,
      scenario_label: presetLabel,
      timestep_minutes: 5.0,
      rainfall_history_mm: rainfallSteps,
      water_level_history_m: waterLevelSteps,
      outgoing_flow_history_lps: outgoingFlowSteps,
      incoming_flow_history_lps: isStart ? null : incomingFlowSteps,
    };

    const clientErr = validateMLPredictRequest(payload);
    if (clientErr) {
      setValidationError(clientErr);
      return;
    }

    setValidationError(null);
    setApiError(null);
    setIsSubmitting(true);
    inFlightRef.current = true;

    try {
      const response = await mlPredictionService.predict(payload);
      setResult(response);
      setHistory((prev) => [
        {
          id: response.prediction_id,
          scenario_label: response.scenario_label,
          node_id: response.node_id,
          node_reliability_status: response.node_reliability_status,
          ttf_minutes: response.ttf_minutes,
          risk_band: response.risk_band,
          threshold_status: response.threshold_status,
          advisory_classifier_score: response.advisory_classifier_score,
          generated_at_utc: response.generated_at_utc,
        },
        ...prev,
      ]);
    } catch (err) {
      setResult(null);
      setApiError(err instanceof Error ? err.message : 'Failed to execute ML prediction.');
    } finally {
      inFlightRef.current = false;
      setIsSubmitting(false);
    }
  };

  return (
    <div className="space-y-6">
      <MLModelInformation metadata={metadata} />

      {metadataWarning && (
        <div
          role="status"
          className="flex items-center gap-2 px-4 py-2.5 rounded-md bg-amber-950/40 border border-amber-700/60 text-amber-200 text-xs font-mono"
        >
          <AlertTriangle className="w-4 h-4 text-amber-400 shrink-0" />
          <span>{metadataWarning}</span>
        </div>
      )}

      <MLScenarioSelector
        selectedScenario={selectedScenario}
        selectedNodeId={selectedNodeId}
        presets={presets}
        onSelectScenario={handleSelectScenario}
      />

      <MLInputCharts
        rainfallSteps={rainfallSteps}
        waterLevelSteps={waterLevelSteps}
        surfaceElevationM={activeNode.surface_elevation_m}
        invertElevationM={activeNode.invert_elevation_m}
      />

      <MLInputForm
        nodes={nodes}
        selectedNodeId={selectedNodeId}
        onChangeNodeId={handleChangeNodeId}
        rainfallSteps={rainfallSteps}
        onChangeRainfallStep={(idx, val) => {
          setValidationError(null);
          setRainfallSteps((prev) => prev.map((v, i) => (i === idx ? val : v)));
        }}
        onApplyUniformRainfallIntensity={(intensityMmHr) => {
          setValidationError(null);
          const stepMm = Number((intensityMmHr / 12.0).toFixed(4));
          setRainfallSteps(Array(24).fill(stepMm));
        }}
        waterLevelSteps={waterLevelSteps}
        onChangeWaterLevelStep={(idx, val) => {
          setValidationError(null);
          setWaterLevelSteps((prev) => prev.map((v, i) => (i === idx ? val : v)));
        }}
        onApplyDepthAboveInvert={(depthM) => {
          setValidationError(null);
          const levelM = Number((activeNode.invert_elevation_m + depthM).toFixed(4));
          setWaterLevelSteps(Array(7).fill(levelM));
        }}
        outgoingFlowSteps={outgoingFlowSteps}
        onChangeOutgoingFlowStep={(idx, val) => {
          setValidationError(null);
          setOutgoingFlowSteps((prev) => prev.map((v, i) => (i === idx ? val : v)));
        }}
        incomingFlowSteps={incomingFlowSteps}
        onChangeIncomingFlowStep={(idx, val) => {
          setValidationError(null);
          setIncomingFlowSteps((prev) => prev.map((v, i) => (i === idx ? val : v)));
        }}
        validationError={validationError}
        isSubmitting={isSubmitting}
        onSubmit={handleSubmit}
        onReset={handleReset}
      />

      <MLPredictionResult result={result} isLoading={isSubmitting} error={apiError} />

      <MLPredictionHistory entries={history} onClearHistory={() => setHistory([])} />
    </div>
  );
};
