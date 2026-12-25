# CityMind

An interactive single-file MATLAB urban disaster-response simulator (`CityMind.m`) built with base MATLAB (no toolboxes required).

> **Note:** Synthetic educational simulation; not a live city digital twin.

## Features

- **7×9 Urban Road Network** with 3 hospitals, dynamic edge congestion (`trafficDemand` + live `edgeLoad`), power-dependent traffic signals, and 3 repair crews.
- **Disaster Scenarios**
  - **No disaster** — baseline traffic and incident stream.
  - **Flood / road closures** — blocks central-weighted road segments according to the configurable **Road Closure Severity** slider (5%–28%).
  - **Power outage** — disables ~65% of powered traffic signals (adding +2 tick delay on adjacent edges) with automatic 15–30 tick repair timers.
  - **Compound disaster** — simultaneous road closures and power outages.
- **Dispatch Strategies**
  - **Baseline (`Nearest / Shortest`)** — greedy assignment minimizing hop count with travel-cost tiebreaking.
  - **Improved (`Urgency + Travel Time`)** — prioritizes incidents by severity and wait age (`10 * severity + 0.04 * age`), then solves optimal distinct ambulance-to-incident routing via bitmask dynamic programming (`optimalAssignment`).
- **Interactive Control Center & Analytics**
  - Configure ambulance count (2–6), incident arrival rate (`Low`, `Medium`, `High`), and road closure severity.
  - Run continuously (`START`), tick-by-tick (`STEP`), pause (`STOP`), or reset (`RESET / NEW SCENARIO`).
  - Click any road segment on the map to inspect its status, congestion, travel time, assigned repair crew, and affected incidents.
  - Live metrics panel, `Incident progress` chart (`Resolved` vs `Active`), and scrolling `EVENT LOG`.

## Requirements

- Base MATLAB (Desktop or MATLAB Online; tested in MATLAB Online R2026b with zero syntax errors via `checkcode`).

## Running the Simulation

1. Open MATLAB (or MATLAB Online) and set the Current Folder to this repository directory.
2. Run:
   ```matlab
   CityMind
   ```
3. Select a **Disaster Scenario**, **Response Strategy**, and parameters in the **CITYMIND CONTROL CENTER**, then press **START** or **STEP**.
