import React from 'react';
import {
  BarChart,
  Bar,
  LineChart,
  Line,
  XAxis,
  YAxis,
  Tooltip,
  ReferenceLine,
  ResponsiveContainer,
} from 'recharts';

interface MLInputChartsProps {
  rainfallSteps: number[];
  waterLevelSteps: number[];
  surfaceElevationM: number;
  invertElevationM: number;
}

const WL_LABELS = ['t-30m', 't-25m', 't-20m', 't-15m', 't-10m', 't-5m', 'Now'];

export const MLInputCharts: React.FC<MLInputChartsProps> = ({
  rainfallSteps,
  waterLevelSteps,
  surfaceElevationM,
  invertElevationM,
}) => {
  const canRenderResponsiveChart = typeof ResizeObserver !== 'undefined';

  const rainData = rainfallSteps.map((val, idx) => ({
    step: idx === 23 ? 'Now' : `-${(23 - idx) * 5}m`,
    mm: Number.isFinite(val) ? val : 0,
  }));

  const wlData = waterLevelSteps.map((val, idx) => ({
    step: WL_LABELS[idx] ?? `t${idx}`,
    level_m: Number.isFinite(val) ? val : invertElevationM,
  }));

  const minDomain = Math.floor((Math.min(invertElevationM, ...wlData.map((d) => d.level_m)) - 0.1) * 10) / 10;
  const maxDomain = Math.ceil((Math.max(surfaceElevationM, ...wlData.map((d) => d.level_m)) + 0.1) * 10) / 10;

  return (
    <section
      aria-label="Input Trend Visualization"
      className="grid grid-cols-1 lg:grid-cols-2 gap-4"
    >
      <div className="bg-slate-900/90 border border-slate-800 rounded-lg p-4 shadow-md">
        <div className="flex items-center justify-between mb-2">
          <h4 className="text-xs font-mono font-bold text-slate-300 uppercase">
            120-Min Rainfall Profile (mm / 5 min)
          </h4>
          <span className="text-[10px] font-mono text-slate-500">24 steps</span>
        </div>
        <div className="h-36 w-full">
          {canRenderResponsiveChart ? (
            <ResponsiveContainer width="100%" height="100%" minWidth={200} minHeight={120}>
              <BarChart data={rainData} margin={{ top: 4, right: 8, left: -18, bottom: 0 }}>
                <XAxis dataKey="step" tick={{ fill: '#94a3b8', fontSize: 10 }} interval={5} />
                <YAxis tick={{ fill: '#94a3b8', fontSize: 10 }} />
                <Tooltip
                  contentStyle={{ backgroundColor: '#0f172a', borderColor: '#334155', fontSize: 11 }}
                />
                <Bar dataKey="mm" fill="#22d3ee" radius={[2, 2, 0, 0]} />
              </BarChart>
            </ResponsiveContainer>
          ) : (
            <div className="h-full flex items-center justify-center text-[11px] font-mono text-slate-500">
              Rainfall chart ({rainData.length} steps)
            </div>
          )}
        </div>
      </div>

      <div className="bg-slate-900/90 border border-slate-800 rounded-lg p-4 shadow-md">
        <div className="flex items-center justify-between mb-2">
          <h4 className="text-xs font-mono font-bold text-slate-300 uppercase">
            30-Min Water Level vs. Surcharge ({surfaceElevationM.toFixed(2)} m)
          </h4>
          <span className="text-[10px] font-mono text-slate-500">7 steps</span>
        </div>
        <div className="h-36 w-full">
          {canRenderResponsiveChart ? (
            <ResponsiveContainer width="100%" height="100%" minWidth={200} minHeight={120}>
              <LineChart data={wlData} margin={{ top: 4, right: 8, left: -8, bottom: 0 }}>
                <XAxis dataKey="step" tick={{ fill: '#94a3b8', fontSize: 10 }} />
                <YAxis domain={[minDomain, maxDomain]} tick={{ fill: '#94a3b8', fontSize: 10 }} />
                <Tooltip
                  contentStyle={{ backgroundColor: '#0f172a', borderColor: '#334155', fontSize: 11 }}
                />
                <ReferenceLine
                  y={surfaceElevationM}
                  stroke="#f43f5e"
                  strokeDasharray="4 4"
                  label={{ value: 'Surface', fill: '#fda4af', fontSize: 10, position: 'insideTopRight' }}
                />
                <Line
                  type="monotone"
                  dataKey="level_m"
                  stroke="#a78bfa"
                  strokeWidth={2}
                  dot={{ r: 3, fill: '#a78bfa' }}
                />
              </LineChart>
            </ResponsiveContainer>
          ) : (
            <div className="h-full flex items-center justify-center text-[11px] font-mono text-slate-500">
              Water-level trend ({wlData.length} steps)
            </div>
          )}
        </div>
      </div>
    </section>
  );
};
