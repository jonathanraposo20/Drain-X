import { describe, it, expect, vi, beforeEach } from 'vitest';
import { render, screen, fireEvent, waitFor } from '@testing-library/react';
import { MLPredictor } from '../pages/MLPredictor';
import { Header } from '../components/Header';
import { mlPredictionService } from '../api/mlPredictionService';
import { DEFAULT_RAINFALL_PRESETS, EXPERIMENTAL_DISCLAIMER_TEXT } from '../components/ml/mlPresets';

const MOCK_RESPONSE = {
  prediction_id: 'ml-pred-test123',
  node_id: 2,
  scenario_label: 'Moderate Rain',
  generated_at_utc: '2026-11-27T02:55:00+00:00',
  experimental_status: 'CONDITIONAL_EXPERIMENTAL_INTEGRATION' as const,
  threshold_status: 'WARNING_ACTIVE' as const,
  warning_triggered: true,
  ttf_minutes: 38.5,
  risk_band: 'HIGH' as const,
  advisory_classifier_score: 0.5412,
  classifier_threshold: 0.3,
  prediction_horizon_minutes: 120.0,
  model_version: '1.1.0-phase5.5',
  classifier_config: 'rf_d8_l10',
  regressor_config: 'hist_gb_log1p_target',
  temporal_persistence_k: 1,
  node_reliability_status: 'NORMAL_EVALUATION' as const,
  node_reliability_note: 'Normal evaluation node in Phase 6 locked test.',
  disclaimer: EXPERIMENTAL_DISCLAIMER_TEXT,
  limitations: ['Trained on one synthetic drainage network (UrbanFloodBench Model_01).'],
};

describe('Phase 7 ML Predictor UI & Navigation', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    global.ResizeObserver = class {
      observe() {}
      unobserve() {}
      disconnect() {}
    };
    vi.spyOn(mlPredictionService, 'getMetadata').mockRejectedValue(new Error('Offline test'));
  });

  it('1 & 15: Header renders ML Model navigation and existing views remain functional', () => {
    const onChangeView = vi.fn();
    render(
      <Header
        mode="SIMULATION"
        operationalState="MONITORING"
        activeAlertsCount={0}
        onToggleMode={vi.fn()}
        isToggling={false}
        activeView="SCADA_TWIN"
        onChangeView={onChangeView}
      />
    );

    const mlNavBtn = screen.getByRole('button', { name: /ML Model/i });
    expect(mlNavBtn).toBeTruthy();
    fireEvent.click(mlNavBtn);
    expect(onChangeView).toHaveBeenCalledWith('ML_PREDICTOR');

    const scadaBtn = screen.getByRole('button', { name: /SCADA TWIN/i });
    fireEvent.click(scadaBtn);
    expect(onChangeView).toHaveBeenCalledWith('SCADA_TWIN');
  });

  it('2 & 12: MLPredictor page loads and displays experimental disclaimer', () => {
    render(<MLPredictor />);
    expect(screen.getByText(/DRAIN-X ML Flood Predictor/i)).toBeTruthy();
    expect(screen.getByText(EXPERIMENTAL_DISCLAIMER_TEXT)).toBeTruthy();
  });

  it('3: Manual input validation rejects negative rainfall before API call', async () => {
    const predictSpy = vi.spyOn(mlPredictionService, 'predict');
    render(<MLPredictor />);

    const firstRainInput = screen.getByLabelText('t-115m') as HTMLInputElement;
    fireEvent.change(firstRainInput, { target: { value: '-5' } });

    const submitBtn = screen.getByRole('button', { name: /Run Experimental ML Prediction/i });
    fireEvent.click(submitBtn);

    await waitFor(() => {
      expect(screen.getByText(/All rainfall values must be finite numbers between 0 and 500 mm/i)).toBeTruthy();
    });
    expect(predictSpy).not.toHaveBeenCalled();

    // P2-02: Editing input clears stale validation error
    fireEvent.change(firstRainInput, { target: { value: '1.5' } });
    expect(screen.queryByText(/All rainfall values must be finite numbers between 0 and 500 mm/i)).toBeNull();
  });

  it('4 & 5: Rainfall presets populate training-derived rainfall AND hydraulics and remain editable', () => {
    render(<MLPredictor />);

    fireEvent.click(screen.getByRole('button', { name: /Heavy Rain/i }));
    const firstRainInput = screen.getByLabelText('t-115m') as HTMLInputElement;
    expect(Number(firstRainInput.value)).toBeCloseTo(
      DEFAULT_RAINFALL_PRESETS[2].rainfall_history_mm[0],
      4
    );

    // Verify Heavy Rain also loaded training-event hydraulic profile for Node 2
    const wlNowInput = screen.getByLabelText('Water Level t (Now) (m)') as HTMLInputElement;
    expect(Number(wlNowInput.value)).toBeCloseTo(
      DEFAULT_RAINFALL_PRESETS[2].node_hydraulics[2].water_level_history_m[6],
      4
    );

    // Edit preset value directly
    fireEvent.change(firstRainInput, { target: { value: '4.25' } });
    expect(firstRainInput.value).toBe('4.25');
  });

  it('P1-02 & P2-03: Quick-fill intensity, depth helper, collapsible editor, and metadata warning work', async () => {
    render(<MLPredictor />);

    // P2-03: Non-blocking metadata fallback warning & no invented version
    await waitFor(() => {
      expect(screen.getByText(/Unable to reach \/api\/v1\/ml\/metadata/i)).toBeTruthy();
      expect(screen.getByText(/Unavailable \(metadata offline\)/i)).toBeTruthy();
    });

    // P1-02: Quick-fill rejects negative intensity
    const intensityInput = screen.getByLabelText(/Quick-Fill Intensity/i) as HTMLInputElement;
    fireEvent.change(intensityInput, { target: { value: '-10' } });
    fireEvent.click(screen.getByRole('button', { name: /Apply Uniform Intensity/i }));
    expect(screen.getByText(/Quick-fill intensity must be between 0 and 6000 mm\/hr/i)).toBeTruthy();

    // P1-02: Quick-fill intensity (24 mm/hr -> 2.0 mm per 5-min step)
    fireEvent.change(intensityInput, { target: { value: '24' } });
    fireEvent.click(screen.getByRole('button', { name: /Apply Uniform Intensity/i }));
    expect((screen.getByLabelText('t-115m') as HTMLInputElement).value).toBe('2');

    // P1-02: Depth-above-invert helper (Node 2 invert 90.7115 + 0.50 = 91.2115)
    const depthInput = screen.getByLabelText(/Depth Above Invert/i) as HTMLInputElement;
    fireEvent.change(depthInput, { target: { value: '0.5' } });
    fireEvent.click(screen.getByRole('button', { name: /Apply Depth to 7 Steps/i }));
    expect(Number((screen.getByLabelText('Water Level t (Now) (m)') as HTMLInputElement).value)).toBeCloseTo(91.2115, 3);

    // P1-02: Collapsible 24-step editor
    fireEvent.click(screen.getByRole('button', { name: /Hide 24-Step Editor/i }));
    expect(screen.queryByLabelText('t-115m')).toBeNull();
  });

  it('6, 7, 8, 10, 13, 14: Submits matching schema, shows loading, prevents duplicates, renders response, and manages session history', async () => {
    let resolveFn!: (val: typeof MOCK_RESPONSE) => void;
    const pendingPromise = new Promise<typeof MOCK_RESPONSE>((res) => {
      resolveFn = res;
    });
    const predictSpy = vi.spyOn(mlPredictionService, 'predict').mockReturnValue(pendingPromise);

    render(<MLPredictor />);

    const submitBtn = screen.getByRole('button', { name: /Run Experimental ML Prediction/i }) as HTMLButtonElement;
    fireEvent.click(submitBtn);

    // Loading state and duplicate submission prevention
    expect(screen.getByText(/Running isolated Phase 5.5 ML inference/i)).toBeTruthy();
    expect(submitBtn.disabled).toBe(true);
    fireEvent.click(submitBtn);
    expect(predictSpy).toHaveBeenCalledTimes(1);

    // Verify request schema
    const sentPayload = predictSpy.mock.calls[0][0];
    expect(sentPayload.node_id).toBe(2);
    expect(sentPayload.timestep_minutes).toBe(5.0);
    expect(sentPayload.rainfall_history_mm).toHaveLength(24);
    expect(sentPayload.water_level_history_m).toHaveLength(7);
    expect(sentPayload.outgoing_flow_history_lps).toHaveLength(7);
    expect(sentPayload.incoming_flow_history_lps).toHaveLength(7);

    // Resolve and verify rendered output & history
    resolveFn(MOCK_RESPONSE);
    await waitFor(() => {
      expect(screen.getAllByText(/~38.5 min/i).length).toBeGreaterThanOrEqual(1);
    });
    expect(screen.getByText(/0.5412/)).toBeTruthy();
    expect(screen.getByText(/Session Prediction History \(1\)/i)).toBeTruthy();

    // Clear history
    const clearBtn = screen.getByRole('button', { name: /Clear History/i });
    fireEvent.click(clearBtn);
    expect(screen.getByText(/Session Prediction History \(0\)/i)).toBeTruthy();
  });

  it('9: Displays API errors gracefully without fabricating predictions', async () => {
    vi.spyOn(mlPredictionService, 'predict').mockRejectedValue(
      new Error('Experimental ML model artifacts are currently unavailable.')
    );

    render(<MLPredictor />);
    fireEvent.click(screen.getByRole('button', { name: /Run Experimental ML Prediction/i }));

    await waitFor(() => {
      expect(screen.getByText(/Prediction Failed/i)).toBeTruthy();
      expect(
        screen.getByText(/Experimental ML model artifacts are currently unavailable/i)
      ).toBeTruthy();
    });
  });

  it('11: Displays explicit advisory-only warning when Node 6 is selected', () => {
    render(<MLPredictor />);
    const select = screen.getByLabelText(/1D Manhole Node ID/i);
    fireEvent.change(select, { target: { value: '6' } });

    expect(screen.getByText(/Node 6 Advisory-Only Warning/i)).toBeTruthy();
  });
});
