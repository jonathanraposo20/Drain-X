import { describe, it, expect, vi, beforeEach } from 'vitest';
import {
  mlPredictionService,
  validateMLPredictRequest,
  ML_REQUEST_TIMEOUT_MS,
} from '../api/mlPredictionService';
import { ApiError } from '../api/client';
import { MLPredictRequest } from '../types/mlPrediction';
import { DEFAULT_RAINFALL_PRESETS } from '../components/ml/mlPresets';

function makeValidRequest(nodeId = 2): MLPredictRequest {
  const preset = DEFAULT_RAINFALL_PRESETS[0];
  const hyd = preset.node_hydraulics[nodeId];
  return {
    node_id: nodeId,
    scenario_label: 'Light Rain',
    timestep_minutes: 5.0,
    rainfall_history_mm: [...preset.rainfall_history_mm],
    water_level_history_m: [...hyd.water_level_history_m],
    outgoing_flow_history_lps: [...hyd.outgoing_flow_history_lps],
    incoming_flow_history_lps: hyd.incoming_flow_history_lps
      ? [...hyd.incoming_flow_history_lps]
      : null,
  };
}

describe('mlPredictionService (P3-02 & P2-01)', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
  });

  it('validates supported nodes, timestep, lengths, and junction incoming flow', () => {
    expect(validateMLPredictRequest(makeValidRequest(2))).toBeNull();
    expect(validateMLPredictRequest(makeValidRequest(6))).toBeNull();

    const badNode = makeValidRequest(2);
    badNode.node_id = 99;
    expect(validateMLPredictRequest(badNode)).toContain('Unsupported node ID');

    const badStep = makeValidRequest(2);
    badStep.timestep_minutes = 10;
    expect(validateMLPredictRequest(badStep)).toContain('Timestep must be 5.0');

    const shortRain = makeValidRequest(2);
    shortRain.rainfall_history_mm = shortRain.rainfall_history_mm.slice(0, 23);
    expect(validateMLPredictRequest(shortRain)).toContain('exactly 24 steps');

    const missingJunctionInc = makeValidRequest(2);
    missingJunctionInc.incoming_flow_history_lps = null;
    expect(validateMLPredictRequest(missingJunctionInc)).toContain('incoming flow history');

    const nonZeroStartInc = makeValidRequest(9);
    nonZeroStartInc.incoming_flow_history_lps = [1, 0, 0, 0, 0, 0, 0];
    expect(validateMLPredictRequest(nonZeroStartInc)).toContain('Start node');
  });

  it('rejects before fetch when client validation fails', async () => {
    const fetchSpy = vi.fn();
    global.fetch = fetchSpy;
    const bad = makeValidRequest(2);
    bad.rainfall_history_mm[0] = -1;

    await expect(mlPredictionService.predict(bad)).rejects.toThrow(ApiError);
    expect(fetchSpy).not.toHaveBeenCalled();
  });

  it('parses FastAPI HTTP error detail cleanly', async () => {
    global.fetch = vi.fn().mockResolvedValue({
      ok: false,
      status: 503,
      text: async () =>
        JSON.stringify({ detail: 'Experimental ML model artifacts are currently unavailable.' }),
    });

    await expect(mlPredictionService.predict(makeValidRequest(2))).rejects.toMatchObject({
      status: 503,
      message: 'Experimental ML model artifacts are currently unavailable.',
    });
  });

  it('aborts and throws 408 ApiError on request timeout', async () => {
    expect(ML_REQUEST_TIMEOUT_MS).toBe(15000);
    const abortErr = new Error('The operation was aborted');
    abortErr.name = 'AbortError';
    global.fetch = vi.fn().mockRejectedValue(abortErr);

    await expect(mlPredictionService.predict(makeValidRequest(2))).rejects.toMatchObject({
      status: 408,
      message: 'Request timed out after 15 seconds while waiting for the ML backend.',
    });
  });
});
