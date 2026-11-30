import { ApiError, getAuthToken } from './client';
import {
  MLMetadataResponse,
  MLPredictRequest,
  MLPredictResponse,
} from '../types/mlPrediction';

const RAW_API_BASE = import.meta.env.VITE_API_BASE_URL;
const API_BASE = RAW_API_BASE ? RAW_API_BASE.replace(/\/+$/, '') + '/api/v1' : '/api/v1';
export const ML_REQUEST_TIMEOUT_MS = 15000;

const SUPPORTED_NODE_IDS = new Set([2, 6, 9, 10, 11]);
const START_NODE_IDS = new Set([6, 9, 10]);

export function validateMLPredictRequest(payload: MLPredictRequest): string | null {
  if (!SUPPORTED_NODE_IDS.has(payload.node_id)) {
    return `Unsupported node ID ${payload.node_id}. Supported nodes: 2, 6, 9, 10, 11.`;
  }
  if (Math.abs(payload.timestep_minutes - 5.0) > 1e-9) {
    return 'Timestep must be 5.0 minutes to match the frozen Phase 5.5 model.';
  }
  if (payload.rainfall_history_mm.length !== 24) {
    return `Rainfall history must contain exactly 24 steps (120 minutes). Received ${payload.rainfall_history_mm.length}.`;
  }
  if (payload.rainfall_history_mm.some((v) => !Number.isFinite(v) || v < 0 || v > 500)) {
    return 'All rainfall values must be finite numbers between 0 and 500 mm.';
  }
  if (payload.water_level_history_m.length < 7 || payload.water_level_history_m.length > 24) {
    return 'Water-level history must contain between 7 and 24 consecutive 5-minute observations.';
  }
  if (payload.water_level_history_m.some((v) => !Number.isFinite(v))) {
    return 'All water-level values must be finite numbers in meters.';
  }
  if (payload.outgoing_flow_history_lps.length !== payload.water_level_history_m.length) {
    return 'Outgoing flow history must have the same length as water-level history.';
  }
  if (payload.outgoing_flow_history_lps.some((v) => !Number.isFinite(v))) {
    return 'All outgoing flow values must be finite numbers in L/s.';
  }

  const isStartNode = START_NODE_IDS.has(payload.node_id);
  if (!isStartNode) {
    if (!payload.incoming_flow_history_lps || payload.incoming_flow_history_lps.length !== payload.water_level_history_m.length) {
      return `Node ${payload.node_id} is a Junction node; incoming flow history (${payload.water_level_history_m.length} values in L/s) is required.`;
    }
    if (payload.incoming_flow_history_lps.some((v) => !Number.isFinite(v))) {
      return 'All incoming flow values must be finite numbers in L/s.';
    }
  } else if (payload.incoming_flow_history_lps !== null) {
    if (payload.incoming_flow_history_lps.length !== payload.water_level_history_m.length) {
      return 'Incoming flow history length must match water-level history length.';
    }
    if (payload.incoming_flow_history_lps.some((v) => !Number.isFinite(v) || Math.abs(v) > 1e-9)) {
      return `Node ${payload.node_id} is a Start node with 0 incoming pipes; incoming flow must be 0 or omitted.`;
    }
  }

  return null;
}

async function mlRequest<T>(endpoint: string, options?: RequestInit): Promise<T> {
  const url = `${API_BASE}${endpoint}`;
  const authToken = getAuthToken();
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
    ...(authToken ? { Authorization: `Bearer ${authToken}` } : {}),
  };

  const controller = new AbortController();
  const timeoutId = setTimeout(() => controller.abort(), ML_REQUEST_TIMEOUT_MS);

  let res: Response;
  try {
    res = await fetch(url, {
      ...options,
      signal: options?.signal ?? controller.signal,
      headers: {
        ...headers,
        ...options?.headers,
      },
    });
  } catch (err) {
    if (err instanceof Error && err.name === 'AbortError') {
      throw new ApiError(
        408,
        'Request timed out after 15 seconds while waiting for the ML backend.'
      );
    }
    throw new ApiError(0, err instanceof Error ? err.message : 'Network error');
  } finally {
    clearTimeout(timeoutId);
  }

  let parsedData: unknown = undefined;
  let rawText = '';
  if (typeof res.text === 'function') {
    try {
      rawText = await res.text();
    } catch {
      rawText = '';
    }
  }
  if (rawText && rawText.trim().length > 0) {
    try {
      parsedData = JSON.parse(rawText);
    } catch {
      parsedData = rawText;
    }
  } else if (typeof res.json === 'function') {
    try {
      parsedData = await res.json();
    } catch {
      parsedData = undefined;
    }
  }

  if (!res.ok) {
    let message = `Request failed (${res.status})`;
    if (parsedData && typeof parsedData === 'object' && 'detail' in parsedData) {
      const detail = (parsedData as Record<string, unknown>).detail;
      if (typeof detail === 'string') {
        message = detail;
      } else if (Array.isArray(detail)) {
        message = detail
          .map((item) =>
            item && typeof item === 'object' && 'msg' in item
              ? String((item as Record<string, unknown>).msg)
              : String(item)
          )
          .join('; ');
      }
    }
    throw new ApiError(res.status, message, parsedData);
  }

  return parsedData as T;
}

export const mlPredictionService = {
  getMetadata: (): Promise<MLMetadataResponse> => {
    return mlRequest<MLMetadataResponse>('/ml/metadata');
  },

  predict: async (payload: MLPredictRequest): Promise<MLPredictResponse> => {
    const validationError = validateMLPredictRequest(payload);
    if (validationError) {
      throw new ApiError(422, validationError);
    }
    return mlRequest<MLPredictResponse>('/ml/predict', {
      method: 'POST',
      body: JSON.stringify(payload),
    });
  },
};
