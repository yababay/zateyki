<script>
	import '#lib/styles/widget.scss';

	// Геометрия SVG-холста
	const W = 580;
	const H = 256;

	// Области двух графиков (в режиме сравнения) и одного графика (в детальном режиме)
	const LEFT_X = 46;
	const LEFT_W = 228;
	const RIGHT_X = 330;
	const RIGHT_W = 228;

	const SINGLE_X = 76;
	const SINGLE_W = 468;

	const PLOT_Y = 34;
	const PLOT_H = 176;

	// Максимальные значения по осям: время 0..6 ч, путь 0..42 км, скорость 0..8 км/ч
	const MAX_T = 6;
	const MAX_S = 42;
	const MAX_V = 8;

	// Состояние управления
	let viewMode = $state('both'); // 'both' | 'path' | 'speed'
	let speed = $state(5); // км/ч
	let s0 = $state(0); // начальный столб (константа C), км
	let t0 = $state(1); // начало интервала, ч
	let t1 = $state(3); // конец интервала, ч

	const VIEW_MODES = Array(
		{ id: 'both', label: 'Оба графика рядом' },
		{ id: 'path', label: 'Путь s(t) и наклон' },
		{ id: 'speed', label: 'Скорость v(t) и площадь' }
	);

	// Гарантируем, что t1 всегда строго больше t0 минимум на 0.5 ч
	function updateT0(val) {
		const num = Number(val);
		t0 = num;
		if (t1 <= t0 + 0.5) {
			t1 = Math.min(MAX_T, t0 + 0.5);
		}
	}

	function updateT1(val) {
		const num = Number(val);
		t1 = num;
		if (t0 >= t1 - 0.5) {
			t0 = Math.max(0, t1 - 0.5);
		}
	}

	// Вычисляемые физические величины
	const dt = $derived(t1 - t0);
	const sAtT0 = $derived(s0 + speed * t0);
	const sAtT1 = $derived(s0 + speed * t1);
	const ds = $derived(sAtT1 - sAtT0); // Приращение пути = интеграл скорости

	// Геометрия графика пути s(t)
	const pathGeom = $derived.by(() => {
		const gx = viewMode === 'path' ? SINGLE_X : LEFT_X;
		const gw = viewMode === 'path' ? SINGLE_W : LEFT_W;

		const toX = (t) => gx + (t / MAX_T) * gw;
		const toY = (s) => PLOT_Y + PLOT_H - (Math.min(MAX_S, s) / MAX_S) * PLOT_H;

		// Полная линия пути от t = 0 до пересечения с границей графика
		const tEnd = speed > 0 ? Math.min(MAX_T, (MAX_S - s0) / speed) : MAX_T;
		const xStart = toX(0);
		const yStart = toY(s0);
		const xEnd = toX(tEnd);
		const yEnd = toY(s0 + speed * tEnd);

		// Точки на границах t0 и t1
		const x0 = toX(t0);
		const y0 = toY(sAtT0);
		const x1 = toX(t1);
		const y1 = toY(sAtT1);

		// Сетка по вертикали (шаг 10 км) и горизонтали (шаг 1 ч)
		const yTicks = Array(0, 10, 20, 30, 40);
		const yGrid = Array();
		for (let i = 0; i < yTicks.length; i += 1) {
			yGrid.push({ val: yTicks[i], y: toY(yTicks[i]) });
		}

		const xGrid = Array();
		for (let t = 0; t <= MAX_T; t += 1) {
			xGrid.push({ val: t, x: toX(t) });
		}

		return {
			gx,
			gw,
			xStart,
			yStart,
			xEnd,
			yEnd,
			x0,
			y0,
			x1,
			y1,
			baseY: toY(0),
			yGrid,
			xGrid
		};
	});

	// Геометрия графика скорости v(t)
	const speedGeom = $derived.by(() => {
		const gx = viewMode === 'speed' ? SINGLE_X : RIGHT_X;
		const gw = viewMode === 'speed' ? SINGLE_W : RIGHT_W;

		const toX = (t) => gx + (t / MAX_T) * gw;
		const toY = (v) => PLOT_Y + PLOT_H - (v / MAX_V) * PLOT_H;

		const lineY = toY(speed);
		const baseY = toY(0);
		const x0 = toX(t0);
		const x1 = toX(t1);

		const yTicks = Array(0, 2, 4, 6, 8);
		const yGrid = Array();
		for (let i = 0; i < yTicks.length; i += 1) {
			yGrid.push({ val: yTicks[i], y: toY(yTicks[i]) });
		}

		const xGrid = Array();
		for (let t = 0; t <= MAX_T; t += 1) {
			xGrid.push({ val: t, x: toX(t) });
		}

		return {
			gx,
			gw,
			xStart: toX(0),
			xEnd: toX(MAX_T),
			lineY,
			baseY,
			x0,
			x1,
			rectW: Math.max(0, x1 - x0),
			rectH: Math.max(0, baseY - lineY),
			yGrid,
			xGrid
		};
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			{#each VIEW_MODES as m}
				<button
					type="button"
					class="z-widget-btn"
					class:active={viewMode === m.id}
					onclick={() => (viewMode = m.id)}
				>
					{m.label}
				</button>
			{/each}
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Скорость v: <b>{speed} км/ч</b></span>
			<input type="range" min="0" max="7" step="1" bind:value={speed} />
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Старт C: <b>{s0} км</b></span>
			<input type="range" min="0" max="10" step="2" bind:value={s0} />
		</div>
	</div>

	<div class="z-widget-toolbar" style="margin-top: -0.35rem;">
		<div class="z-widget-group">
			<span class="z-widget-label">От t₀ = <b>{t0.toFixed(1)} ч</b></span>
			<input
				type="range"
				min="0"
				max="4.5"
				step="0.5"
				value={t0}
				oninput={(e) => updateT0(e.currentTarget.value)}
			/>
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">До t₁ = <b>{t1.toFixed(1)} ч</b></span>
			<input
				type="range"
				min="1"
				max="6"
				step="0.5"
				value={t1}
				oninput={(e) => updateT1(e.currentTarget.value)}
			/>
		</div>

		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				onclick={() => {
					speed = 5;
					s0 = 0;
					t0 = 1;
					t1 = 3;
				}}
			>
				Эталон (5 км/ч, 1..3 ч)
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Сравнение графика пути s(t) и графика скорости v(t) при равномерном движении"
		>
			<!-- ЛЕВЫЙ / ПЕРВЫЙ ГРАФИК: ПУТЬ s(t) (ПЕРВООБРАЗНАЯ) -->
			{#if viewMode === 'both' || viewMode === 'path'}
				<text
					x={pathGeom.gx + pathGeom.gw / 2}
					y="18"
					text-anchor="middle"
					fill="var(--w-text-main)"
					font-size="9.5"
					font-weight="700"
				>
					1. Первообразная: путь s(t) = {speed}t + {s0}
				</text>

				<rect
					x={pathGeom.gx}
					y={PLOT_Y}
					width={pathGeom.gw}
					height={PLOT_H}
					fill="rgba(255, 255, 255, 0.015)"
					stroke="var(--w-border-control)"
					stroke-width="1"
				/>

				<!-- Сетка и подписи осей графика пути -->
				{#each pathGeom.yGrid as yg}
					<line
						x1={pathGeom.gx}
						y1={yg.y}
						x2={pathGeom.gx + pathGeom.gw}
						y2={yg.y}
						stroke="var(--w-border-subtle)"
						stroke-width="1"
					/>
					<text
						x={pathGeom.gx - 5}
						y={yg.y + 3}
						text-anchor="end"
						fill="var(--w-text-dim)"
						font-size="8"
					>
						{yg.val}
					</text>
				{/each}

				{#each pathGeom.xGrid as xg}
					<line
						x1={xg.x}
						y1={PLOT_Y}
						x2={xg.x}
						y2={PLOT_Y + PLOT_H}
						stroke="var(--w-border-subtle)"
						stroke-width="1"
					/>
					<text
						x={xg.x}
						y={PLOT_Y + PLOT_H + 13}
						text-anchor="middle"
						fill="var(--w-text-dim)"
						font-size="8"
					>
						{xg.val} ч
					</text>
				{/each}

				<text
					x={pathGeom.gx - 24}
					y={PLOT_Y + PLOT_H / 2}
					text-anchor="middle"
					fill="var(--w-text-muted)"
					font-size="8.2"
					transform="rotate(-90, {pathGeom.gx - 24}, {PLOT_Y + PLOT_H / 2})"
				>
					Путь s (км)
				</text>

				<!-- Треугольник крутизны (производной) Δs / Δt -->
				{#if pathGeom.x1 > pathGeom.x0 + 4}
					<polygon
						points="{pathGeom.x0},{pathGeom.y0} {pathGeom.x1},{pathGeom.y0} {pathGeom.x1},{pathGeom.y1}"
						fill="#38bdf8"
						fill-opacity="0.16"
					/>
					<!-- Горизонтальный катет Δt -->
					<line
						x1={pathGeom.x0}
						y1={pathGeom.y0}
						x2={pathGeom.x1}
						y2={pathGeom.y0}
						stroke="#38bdf8"
						stroke-width="1.4"
						stroke-dasharray="3,2"
					/>
					<!-- Вертикальный катет Δs -->
					<line
						x1={pathGeom.x1}
						y1={pathGeom.y0}
						x2={pathGeom.x1}
						y2={pathGeom.y1}
						stroke="var(--w-accent)"
						stroke-width="1.8"
					/>

					{#if pathGeom.x1 - pathGeom.x0 > 34}
						<text
							x={(pathGeom.x0 + pathGeom.x1) / 2}
							y={pathGeom.y0 + 11}
							text-anchor="middle"
							fill="#38bdf8"
							font-size="8"
							font-weight="700"
						>
							Δt = {dt.toFixed(1)} ч
						</text>
					{/if}

					{#if Math.abs(pathGeom.y0 - pathGeom.y1) > 14}
						<text
							x={pathGeom.x1 + 5}
							y={(pathGeom.y0 + pathGeom.y1) / 2 + 3}
							text-anchor="start"
							fill="var(--w-accent)"
							font-size="8"
							font-weight="700"
						>
							Δs = {ds.toFixed(1)} км
						</text>
					{/if}
				{/if}

				<!-- Наклонная прямая пути s(t) -->
				<line
					x1={pathGeom.xStart}
					y1={pathGeom.yStart}
					x2={pathGeom.xEnd}
					y2={pathGeom.yEnd}
					stroke="var(--w-accent)"
					stroke-width="2.5"
				/>

				<!-- Точки начала и конца интервала -->
				<circle
					cx={pathGeom.x0}
					cy={pathGeom.y0}
					r="4"
					fill="var(--w-accent)"
					stroke="var(--w-bg-stage)"
					stroke-width="1.3"
				/>
				<circle
					cx={pathGeom.x1}
					cy={pathGeom.y1}
					r="4"
					fill="var(--w-accent)"
					stroke="var(--w-bg-stage)"
					stroke-width="1.3"
				/>

				<text
					x={pathGeom.gx + pathGeom.gw / 2}
					y="242"
					text-anchor="middle"
					fill="var(--w-text-muted)"
					font-size="8.2"
				>
					Наклон линии = Δs / Δt = {ds.toFixed(1)} / {dt.toFixed(1)} = {speed} км/ч
				</text>
			{/if}

			<!-- ПРАВЫЙ / ВТОРОЙ ГРАФИК: СКОРОСТЬ v(t) (ПРОИЗВОДНАЯ И ПЛОЩАДЬ-ИНТЕГРАЛ) -->
			{#if viewMode === 'both' || viewMode === 'speed'}
				<text
					x={speedGeom.gx + speedGeom.gw / 2}
					y="18"
					text-anchor="middle"
					fill="var(--w-text-main)"
					font-size="9.5"
					font-weight="700"
				>
					2. Производная: скорость v(t) = {speed} км/ч
				</text>

				<rect
					x={speedGeom.gx}
					y={PLOT_Y}
					width={speedGeom.gw}
					height={PLOT_H}
					fill="rgba(255, 255, 255, 0.015)"
					stroke="var(--w-border-control)"
					stroke-width="1"
				/>

				<!-- Сетка и подписи осей графика скорости -->
				{#each speedGeom.yGrid as yg}
					<line
						x1={speedGeom.gx}
						y1={yg.y}
						x2={speedGeom.gx + speedGeom.gw}
						y2={yg.y}
						stroke="var(--w-border-subtle)"
						stroke-width="1"
					/>
					<text
						x={speedGeom.gx - 5}
						y={yg.y + 3}
						text-anchor="end"
						fill="var(--w-text-dim)"
						font-size="8"
					>
						{yg.val}
					</text>
				{/each}

				{#each speedGeom.xGrid as xg}
					<line
						x1={xg.x}
						y1={PLOT_Y}
						x2={xg.x}
						y2={PLOT_Y + PLOT_H}
						stroke="var(--w-border-subtle)"
						stroke-width="1"
					/>
					<text
						x={xg.x}
						y={PLOT_Y + PLOT_H + 13}
						text-anchor="middle"
						fill="var(--w-text-dim)"
						font-size="8"
					>
						{xg.val} ч
					</text>
				{/each}

				<text
					x={speedGeom.gx - 22}
					y={PLOT_Y + PLOT_H / 2}
					text-anchor="middle"
					fill="#38bdf8"
					font-size="8.2"
					transform="rotate(-90, {speedGeom.gx - 22}, {PLOT_Y + PLOT_H / 2})"
				>
					Скорость v (км/ч)
				</text>

				<!-- Прямоугольник площади (определённый интеграл от t0 до t1) -->
				{#if speedGeom.rectW > 0 && speedGeom.rectH > 0}
					<rect
						x={speedGeom.x0}
						y={speedGeom.lineY}
						width={speedGeom.rectW}
						height={speedGeom.rectH}
						fill="var(--w-accent)"
						fill-opacity="0.24"
						stroke="var(--w-accent)"
						stroke-width="1.2"
						stroke-dasharray="3,2"
					/>

					{#if speedGeom.rectW > 42 && speedGeom.rectH > 22}
						<text
							x={speedGeom.x0 + speedGeom.rectW / 2}
							y={speedGeom.lineY + speedGeom.rectH / 2 + 3}
							text-anchor="middle"
							fill="var(--w-accent)"
							font-size="8.8"
							font-weight="700"
						>
							S = {ds.toFixed(1)} км
						</text>
					{/if}
				{/if}

				<!-- Границы интегрирования t0 и t1 -->
				<line
					x1={speedGeom.x0}
					y1={speedGeom.lineY}
					x2={speedGeom.x0}
					y2={speedGeom.baseY}
					stroke="var(--w-text-muted)"
					stroke-width="1.2"
				/>
				<line
					x1={speedGeom.x1}
					y1={speedGeom.lineY}
					x2={speedGeom.x1}
					y2={speedGeom.baseY}
					stroke="var(--w-text-muted)"
					stroke-width="1.2"
				/>

				<!-- Горизонтальная линия скорости v(t) -->
				<line
					x1={speedGeom.xStart}
					y1={speedGeom.lineY}
					x2={speedGeom.xEnd}
					y2={speedGeom.lineY}
					stroke="#38bdf8"
					stroke-width="2.6"
				/>

				<text
					x={speedGeom.gx + speedGeom.gw / 2}
					y="242"
					text-anchor="middle"
					fill="var(--w-text-muted)"
					font-size="8.2"
				>
					Площадь = ∫ v dt = {speed} × ({t1.toFixed(1)} − {t0.toFixed(1)}) = {ds.toFixed(1)} км
				</text>
			{/if}
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>Единство двух картин:</b> на первом графике крутизна подъёма наклонной линии даёт высоту горизонтальной линии на втором графике 
            (<b>производная</b> v = {speed} км/ч. А закрашенная площадь прямоугольника под горизонтальной линией на интервале от <b>{t0.toFixed(1)} ч</b> до <b>{t1.toFixed(1)} ч</b> в точности равна приросту пути на первом графике: <b>{sAtT1.toFixed(1)} − {sAtT0.toFixed(1)} = {ds.toFixed(1)} км</b> (<b>интеграл</b>). Обратите внимание: сдвиг стартового столба <b>C</b> поднимает наклонную линию, но не меняет ни её наклон, ни площадь прямоугольника!
		</div>
	</div>
</div>
