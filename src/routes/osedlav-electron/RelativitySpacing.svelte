<script>
  // Режим визуализации: 'radar' (световой импульс) | 'minkowski' (диаграмма пространства-времени)
  let mode = $state('radar');

  // Система отсчёта: 'lab' (Земля / лаборатория) | 'electron' (наблюдатель на электроне № 14)
  let frame = $state('lab');

  // Скорость дрейфа электронов v/c (от 0 до 0.85 для наглядности)
  let beta = $state(0.6);

  // Управление анимацией
  let isPlaying = $state(true);
  let time = $state(0);

  // Лоренц-фактор gamma = 1 / sqrt(1 - v^2/c^2)
  let gamma = $derived(1 / Math.sqrt(1 - beta * beta));

  // Базовый шаг решётки в лабораторной системе (в пикселях)
  const BASE_STEP = 90;
  const CENTER_X = 320;

  // Номера частиц: протоны (нечётные) и электроны (чётные)
const protonIds = Array.of(7, 9, 11, 13, 15, 17, 19, 21);
const electronIds = Array.of(8, 10, 12, 14, 16, 18, 20, 22);


  // Визуальная скорость движения частиц (пикселей в секунду при c = 180 px/s)
  const C_SPEED = 180;
  let vPx = $derived(beta * C_SPEED);

  // ==========================================
  // ЛОГИКА ДЛЯ РЕЖИМА 1: СВЕТОВОЙ ИМПУЛЬС (РАДАР)
  // ==========================================

  // В лабораторной системе шаг протонов и электронов одинаков (BASE_STEP).
  // В системе электрона № 14 шаг электронов растягивается в gamma раз,
  // а шаг протонов сжимается в gamma раз.
  let protonStep = $derived(frame === 'lab' ? BASE_STEP : BASE_STEP / gamma);
  let electronStep = $derived(frame === 'lab' ? BASE_STEP : BASE_STEP * gamma);

  // Позиции протонов по X
  let protons = $derived.by(() => {
    // В системе электрона протоны движутся влево со скоростью -vPx
    const shift = frame === 'lab' ? 0 : (-vPx * time) % protonStep;
    return protonIds.map((id, idx) => {
      // Привязываем так, чтобы при t=0 протоны 11,13,15,17 были в центре
      const offsetIndex = idx - 2.5;
      const x = CENTER_X + offsetIndex * protonStep + shift;
      return { id, x };
    });
  });

  // Позиции электронов по X (№ 14 — опорный наблюдатель)
  let electrons = $derived.by(() => {
    // В системе лаборатории электроны едут вправо со скоростью +vPx
    // В системе электрона № 14 они неподвижны
    const shift = frame === 'lab' ? (vPx * time) % electronStep : 0;
    return electronIds.map((id) => {
      // № 14 имеет индекс относительно центра: в 'electron' он строго на CENTER_X - 45
      const relIndex = (id - 14) / 2;
      const anchorX = CENTER_X - BASE_STEP / 2;
      const x = anchorX + relIndex * electronStep + shift;
      return { id, x, isObserver: id === 14, isTarget: id === 12 };
    });
  });

  // Расчёт цикла фотона между № 14 и № 12 (расстояние 1 шаг = BASE_STEP в лаб. системе)
  // 1) В лаборатории:
  //    Туда (влево, навстречу потоку): t1 = L / (c + v)
  //    Обратно (вправо, вдогонку № 14): t2 = L / (c - v)
  //    Полный цикл в лаб. времени: T_lab = t1 + t2 = (2 * L / c) * gamma^2
  // 2) В системе электрона № 14:
  //    Расстояние L' = L * gamma, скорость света c в обе стороны.
  //    Туда: t1' = (L * gamma) / c
  //    Обратно: t2' = (L * gamma) / c
  //    Полный цикл по часам № 14: T_el = (2 * L / c) * gamma
  let radarState = $derived.by(() => {
    const L = BASE_STEP;
    const t0 = (2 * L) / C_SPEED; // эталонное время туда-обратно при v = 0

    if (frame === 'lab') {
      const t1 = L / (C_SPEED + vPx);
      const t2 = L / (C_SPEED - vPx);
      const totalT = t1 + t2;
      const cycleTime = time % totalT;

      // Текущая координата X электрона № 14 в момент cycleTime
      const anchorX = CENTER_X - BASE_STEP / 2 + ((vPx * time) % electronStep);
      const el14X = anchorX;
      const el12X = anchorX - electronStep;

      let photonX = el14X;
      let direction = 'left';

      if (cycleTime <= t1) {
        // Фотон летит влево от № 14 к № 12
        const progress = cycleTime / t1;
        // № 14 в момент испускания был на (el14X - vPx * cycleTime)
        const emitX = el14X - vPx * cycleTime;
        photonX = emitX - C_SPEED * cycleTime;
        direction = 'left';
      } else {
        // Фотон отразился от № 12 и догоняет № 14 вправо
        const dt = cycleTime - t1;
        const reflectX = el12X - vPx * dt;
        photonX = reflectX + C_SPEED * dt;
        direction = 'right';
      }

      return {
        photonX,
        el14X,
        el12X,
        direction,
        roundTripRatio: (totalT / t0).toFixed(2),
        properRatio: gamma.toFixed(2)
      };
    } else {
      // В системе отсчёта электрона № 14 (он неподвижен, шаг L' = L * gamma)
      const L_prime = L * gamma;
      const t1 = L_prime / C_SPEED;
      const totalT = 2 * t1;
      const cycleTime = time % totalT;

      const el14X = CENTER_X - BASE_STEP / 2;
      const el12X = el14X - electronStep;

      let photonX = el14X;
      let direction = 'left';

      if (cycleTime <= t1) {
        const progress = cycleTime / t1;
        photonX = el14X - progress * electronStep;
        direction = 'left';
      } else {
        const progress = (cycleTime - t1) / t1;
        photonX = el12X + progress * electronStep;
        direction = 'right';
      }

      return {
        photonX,
        el14X,
        el12X,
        direction,
        roundTripRatio: (totalT / t0).toFixed(2),
        properRatio: gamma.toFixed(2)
      };
    }
  });

  // ==========================================
  // ЛОГИКА ДЛЯ РЕЖИМА 2: ДИАГРАММА МИНКОВСКОГО
  // ==========================================
  // Ось X — координата вдоль провода, ось Y — время ct (вверх).
  // Начало координат (0,0) совмещено с электроном № 14.
  const MINK_ORIGIN_X = 320;
  const MINK_ORIGIN_Y = 230;
  const MINK_STEP = 68;

  let minkowskiData = $derived.by(() => {
    // Мировые линии протонов (вертикальные в лаб. системе: x = const)
    const pLines = [-2, -1, 0, 1, 2].map((k, i) => {
      const id = 11 + i * 2;
      // Сдвигаем так, чтобы при t=0 № 14 совпадал с протоном № 13 (или рядом)
      const x0 = k * MINK_STEP;
      // Пересечение мировой линии протона x = x0 с линией одновременности электрона ct = beta * x
      const ctIntersect = beta * x0;
      return {
        id,
        xTop: MINK_ORIGIN_X + x0,
        xBottom: MINK_ORIGIN_X + x0,
        intersectX: MINK_ORIGIN_X + x0,
        intersectY: MINK_ORIGIN_Y - ctIntersect
      };
    });

    // Мировые линии электронов (наклонены под углом: x = x0 + beta * ct)
    const eLines = [-2, -1, 0, 1, 2].map((k, i) => {
      const id = 10 + i * 2; // k=0 -> № 14
      const x0 = k * MINK_STEP;
      const yTop = 30;
      const yBottom = 350;
      const ctTop = MINK_ORIGIN_Y - yTop;
      const ctBottom = MINK_ORIGIN_Y - yBottom;

      // Пересечение x = x0 + beta * ct с линией одновременности электрона ct = beta * x:
      // ct = beta * (x0 + beta * ct) => ct * (1 - beta^2) = beta * x0 => ct = beta * x0 * gamma^2
      const ctInt = beta * x0 * gamma * gamma;
      const xInt = x0 + beta * ctInt;

      return {
        id,
        isObserver: id === 14,
        xTop: MINK_ORIGIN_X + x0 + beta * ctTop,
        yTop,
        xBottom: MINK_ORIGIN_X + x0 + beta * ctBottom,
        yBottom,
        // Пересечение с горизонталью лаборатории (ct = 0)
        labX: MINK_ORIGIN_X + x0,
        labY: MINK_ORIGIN_Y,
        // Пересечение с наклонной осью одновременности электрона (ct = beta * x)
        elX: MINK_ORIGIN_X + xInt,
        elY: MINK_ORIGIN_Y - ctInt
      };
    });

    // Координаты наклонной линии "настоящего" для электрона № 14: ct = beta * x
    const spanX = 290;
    const simLine = {
      x1: MINK_ORIGIN_X - spanX,
      y1: MINK_ORIGIN_Y - beta * -spanX,
      x2: MINK_ORIGIN_X + spanX,
      y2: MINK_ORIGIN_Y - beta * spanX
    };

    return { pLines, eLines, simLine };
  });

  // Цикл анимации requestAnimationFrame
  $effect(() => {
    if (!isPlaying || mode !== 'radar') return;

    let rafId;
    let lastTs = performance.now();

    const tick = (now) => {
      const dt = (now - lastTs) / 1000;
      lastTs = now;
      time += dt;
      rafId = requestAnimationFrame(tick);
    };

    rafId = requestAnimationFrame(tick);
    return () => cancelAnimationFrame(rafId);
  });

  function resetAnimation() {
    time = 0;
  }
</script>
<div class="relativity-widget">
  <!-- Верхняя панель выбора режима визуализации -->
  <div class="mode-tabs" role="tablist">
    <button
      role="tab"
      aria-selected={mode === 'radar'}
      class:active={mode === 'radar'}
      onclick={() => (mode = 'radar')}
    >
      1. Световой радар (№ 14 ↔ № 12)
    </button>
    <button
      role="tab"
      aria-selected={mode === 'minkowski'}
      class:active={mode === 'minkowski'}
      onclick={() => (mode = 'minkowski')}
    >
      2. Срез одновременности (Минковский)
    </button>
  </div>

  <!-- Панель общих параметров (скорость и система отсчёта) -->
  <div class="controls-bar">
    <label class="slider-control">
      <span>Скорость тока <strong>v</strong>: <code>{(beta * 100).toFixed(0)}% c</code> (γ = {gamma.toFixed(2)})</span>
      <input type="range" min="0" max="0.82" step="0.02" bind:value={beta} />
    </label>

    {#if mode === 'radar'}
      <div class="frame-switch">
        <button
          class:active={frame === 'lab'}
          onclick={() => (frame = 'lab')}
        >
          Взгляд с Земли
        </button>
        <button
          class:active={frame === 'electron'}
          onclick={() => (frame = 'electron')}
        >
          Верхом на № 14
        </button>
      </div>
    {/if}
  </div>

  <!-- ХОЛСТ ВИЗУАЛИЗАЦИИ -->
  <div class="canvas-wrapper">
    {#if mode === 'radar'}
      <svg viewBox="0 0 640 250" class="scene-svg">
        <defs>
          <marker id="arrow-gold" viewBox="0 0 10 10" refX="6" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse">
            <path d="M 0 1 L 10 5 L 0 9 z" fill="#f59e0b" />
          </marker>
        </defs>

        <!-- Направляющие линии кристаллической решётки и электронного потока -->
        <line x1="20" y1="75" x2="620" y2="75" class="track-line" />
        <line x1="20" y1="155" x2="620" y2="155" class="track-line" />

        <!-- Подписи рядов -->
        <text x="24" y="50" class="row-label proton-label">
          Ионы решётки (+) {frame === 'lab' ? '— покоятся' : '— летят влево (сжаты в γ раз)'}
        </text>
        <text x="24" y="205" class="row-label electron-label">
          Электроны тока (−) {frame === 'lab' ? '— бегут вправо' : '— покоятся (растянуты в γ раз)'}
        </text>

        <!-- Ряд протонов (нечётные: 11, 13, 15, 17...) -->
        {#each protons as p (p.id)}
          <g transform="translate({p.x}, 75)">
            <circle r="16" class="particle proton" />
            <text y="4" class="particle-id">{p.id}</text>
          </g>
        {/each}

        <!-- Ряд электронов (чётные: 10, 12, 14, 16, 18...) -->
        {#each electrons as el (el.id)}
          <g transform="translate({el.x}, 155)">
            {#if el.isObserver}
              <!-- Пульсирующий контур наблюдателя на № 14 -->
              <circle r="23" class="observer-ring" />
            {/if}
            <circle
              r="16"
              class="particle electron"
              class:observer={el.isObserver}
              class:target={el.isTarget}
            />
            <text y="4" class="particle-id">{el.id}</text>
            {#if el.isObserver}
              <text y="33" class="observer-tag">Вы здесь</text>
            {/if}
          </g>
        {/each}

        <!-- Линия измерения расстояния и летящий фотон между № 14 и № 12 -->
        {#if beta > 0 || isPlaying}
          <line
            x1={radarState.el12X}
            y1="122"
            x2={radarState.el14X}
            y2="122"
            class="measure-span"
          />
          <text
            x={(radarState.el12X + radarState.el14X) / 2}
            y="114"
            class="measure-text"
          >
            L = {frame === 'lab' ? '1.00 L₀' : `${gamma.toFixed(2)} L₀`}
          </text>

          <!-- Фотон (световой импульс) -->
          <g transform="translate({radarState.photonX}, 122)">
            <circle r="6" class="photon-glow" />
            <circle r="3.5" class="photon-core" />
          </g>
        {/if}
      </svg>

      <!-- Поясняющая телеметрия под радаром -->
      <div class="telemetry-bar">
        <div class="telemetry-item">
          <span class="label">Время сигнала туда-обратно:</span>
          <strong>{radarState.roundTripRatio} × t₀</strong>
          <small>
            {frame === 'lab'
              ? '(на обратном пути свет догоняет убегающий № 14)'
              : '(по часам № 14 свет идёт дольше, значит сосед дальше)'}
          </small>
        </div>

        <div class="playback-btns">
          <button onclick={() => (isPlaying = !isPlaying)}>
            {isPlaying ? 'Пауза' : 'Пуск'}
          </button>
          <button onclick={resetAnimation}>Сброс</button>
        </div>
      </div>

    {:else}
      <!-- РЕЖИМ 2: ДИАГРАММА ПРОСТРАНСТВА-ВРЕМЕНИ (МИНКОВСКОГО) -->
      <svg viewBox="0 0 640 380" class="scene-svg minkowski-svg">
        <!-- Координатные оси лаборатории -->
        <line x1="30" y1={MINK_ORIGIN_Y} x2="610" y2={MINK_ORIGIN_Y} class="axis-line" />
        <line x1={MINK_ORIGIN_X} y1="360" x2={MINK_ORIGIN_X} y2="20" class="axis-line" />
        <text x="530" y={MINK_ORIGIN_Y - 8} class="axis-label">Провод (x)</text>
        <text x={MINK_ORIGIN_X + 8} y="32" class="axis-label">Время Земли (ct)</text>

        <!-- Горизонтальный срез «настоящего» для Земли -->
        <text x="36" y={MINK_ORIGIN_Y - 8} class="sim-label lab-sim">
          «Сейчас» на Земле (t = 0)
        </text>

        <!-- Мировые линии протонов (вертикальные красные) -->
        {#each minkowskiData.pLines as p (p.id)}
          <line
            x1={p.xBottom}
            y1="350"
            x2={p.xTop}
            y2="30"
            class="worldline proton-wl"
          />
          <text x={p.xTop} y="22" class="wl-id proton-text">{p.id}</text>
          <!-- Точка пересечения с «настоящим» электрона № 14 -->
          <circle cx={p.intersectX} cy={p.intersectY} r="4.5" class="intersect-dot proton-dot" />
        {/each}

        <!-- Мировые линии электронов (наклонные синие) -->
        {#each minkowskiData.eLines as el (el.id)}
          <line
            x1={el.xBottom}
            y1={el.yBottom}
            x2={el.xTop}
            y2={el.yTop}
            class="worldline electron-wl"
            class:observer-wl={el.isObserver}
          />
          <text x={el.xTop} y="22" class="wl-id electron-text">{el.id}</text>

          <!-- Пересечение с временем Земли -->
          <circle cx={el.labX} cy={el.labY} r="4" class="intersect-dot lab-dot" />

          <!-- Пересечение с наклонным «настоящим» электрона № 14 -->
          <circle
            cx={el.elX}
            cy={el.elY}
            r={el.isObserver ? 6.5 : 5}
            class="intersect-dot electron-dot"
          />
        {/each}

        <!-- Наклонная линия одновременности электрона № 14 -->
        <line
          x1={minkowskiData.simLine.x1}
          y1={minkowskiData.simLine.y1}
          x2={minkowskiData.simLine.x2}
          y2={minkowskiData.simLine.y2}
          class="sim-line-electron"
        />
        <text
          x={minkowskiData.simLine.x2 - 175}
          y={minkowskiData.simLine.y2 - 10}
          class="sim-label el-sim"
        >
          «Сейчас» для электрона № 14
        </text>
      </svg>

      <div class="telemetry-bar">
        <div class="telemetry-item">
          <span class="label">Геометрия одновременности:</span>
          <small>
            Покрутите ползунок скорости <strong>v</strong>: линия «Сейчас» для № 14 наклоняется,
            и точки пересечения с синими линиями (электронами) разъезжаются дальше друг от друга,
            чем с красными (протонами).
          </small>
        </div>
      </div>
    {/if}
  </div>
</div>

<style lang="scss">
  .relativity-widget {
    margin: 2rem 0;
    padding: 1.25rem;
    border-radius: 12px;
    background: var(--widget-bg, #f8fafc);
    border: 1px solid var(--widget-border, #e2e8f0);
    font-family: system-ui, -apple-system, sans-serif;
    color: #1e293b;
  }

  .mode-tabs {
    display: flex;
    gap: 0.5rem;
    margin-bottom: 1rem;
    border-bottom: 1px solid #cbd5e1;
    padding-bottom: 0.75rem;
    flex-wrap: wrap;

    button {
      padding: 0.5rem 0.9rem;
      border: 1px solid #cbd5e1;
      border-radius: 8px;
      background: #ffffff;
      color: #475569;
      font-size: 0.9rem;
      font-weight: 600;
      cursor: pointer;
      transition: all 0.15s ease;

      &:hover {
        background: #f1f5f9;
      }

      &.active {
        background: #0f172a;
        color: #ffffff;
        border-color: #0f172a;
      }
    }
  }

  .controls-bar {
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 1rem;
    margin-bottom: 1rem;
    flex-wrap: wrap;
  }

  .slider-control {
    display: flex;
    flex-direction: column;
    gap: 0.35rem;
    flex: 1;
    min-width: 220px;
    font-size: 0.9rem;

    input[type='range'] {
      width: 100%;
      accent-color: #2563eb;
      cursor: pointer;
    }
  }

  .frame-switch {
    display: inline-flex;
    background: #e2e8f0;
    padding: 3px;
    border-radius: 8px;

    button {
      padding: 0.45rem 0.85rem;
      border: none;
      border-radius: 6px;
      background: transparent;
      color: #475569;
      font-size: 0.85rem;
      font-weight: 600;
      cursor: pointer;
      transition: all 0.15s ease;

      &.active {
        background: #ffffff;
        color: #0f172a;
        box-shadow: 0 1px 3px rgba(0, 0, 0, 0.12);
      }
    }
  }

  .canvas-wrapper {
    background: #ffffff;
    border: 1px solid #e2e8f0;
    border-radius: 10px;
    overflow: hidden;
  }

  .scene-svg {
    width: 100%;
    height: auto;
    display: block;
  }

  .track-line {
    stroke: #e2e8f0;
    stroke-width: 2;
    stroke-dasharray: 4 4;
  }

  .row-label {
    font-size: 12px;
    font-weight: 600;
  }
  .proton-label {
    fill: #dc2626;
  }
.electron-label {
fill: #2563eb;
}
.particle {
stroke-width: 2;
transition: fill 0.2s;
&.proton {
fill: #ef4444;
stroke: #b91c1c;
}
&.electron {
fill: #3b82f6;
stroke: #1d4ed8;
}
&.observer {
fill: #1d4ed8;
stroke: #f59e0b;
stroke-width: 3;
}
&.target {
stroke: #0ea5e9;
stroke-width: 2.5;
}
}
.observer-ring {
fill: none;
stroke: #f59e0b;
stroke-width: 2;
stroke-dasharray: 4 3;
animation: spin 8s linear infinite;
}
@keyframes spin {
from {
transform: rotate(0deg);
}
to {
transform: rotate(360deg);
}
}
.particle-id {
fill: #ffffff;
font-size: 11px;
font-weight: 700;
text-anchor: middle;
user-select: none;
}
.observer-tag {
fill: #d97706;
font-size: 11px;
font-weight: 700;
text-anchor: middle;
}
.measure-span {
stroke: #94a3b8;
stroke-width: 1.5;
stroke-dasharray: 3 3;
}
.measure-text {
fill: #475569;
font-size: 11px;
font-weight: 600;
text-anchor: middle;
}
.photon-glow {
fill: rgba(245, 158, 11, 0.35);
}
.photon-core {
fill: #f59e0b;
}
/* Стили диаграммы Минковского */
.axis-line {
stroke: #94a3b8;
stroke-width: 1.5;
}
.axis-label {
fill: #64748b;
font-size: 11px;
font-weight: 600;
}
.worldline {
stroke-width: 2;
opacity: 0.75;
}
.proton-wl {
stroke: #ef4444;
}
.electron-wl {
stroke: #3b82f6;
}
.observer-wl {
stroke-width: 3.5;
opacity: 1;
}
.wl-id {
font-size: 11px;
font-weight: 700;
text-anchor: middle;
}
.proton-text {
fill: #dc2626;
}
.electron-text {
fill: #2563eb;
}
.sim-line-electron {
stroke: #d97706;
stroke-width: 2.5;
stroke-dasharray: 6 4;
}
.sim-label {
font-size: 11px;
font-weight: 700;
}
.lab-sim {
fill: #64748b;
}
.el-sim {
fill: #d97706;
}
.intersect-dot {
stroke: #ffffff;
stroke-width: 1.5;
}
.proton-dot {
fill: #dc2626;
}
.electron-dot {
fill: #1d4ed8;
}
.lab-dot {
fill: #94a3b8;
}
.telemetry-bar {
display: flex;
justify-content: space-between;
align-items: center;
gap: 1rem;
padding: 0.75rem 1rem;
background: #f1f5f9;
border-top: 1px solid #e2e8f0;
font-size: 0.85rem;
flex-wrap: wrap;
.telemetry-item {
display: flex;
align-items: baseline;
gap: 0.5rem;
flex-wrap: wrap;
small {
color: #64748b;
}
}
}
.playback-btns {
display: flex;
gap: 0.4rem;
button {
padding: 0.35rem 0.75rem;
border: 1px solid #cbd5e1;
border-radius: 6px;
background: #ffffff;
font-size: 0.8rem;
font-weight: 600;
cursor: pointer;
&:hover {
background: #e2e8f0;
}
}
}
</style>