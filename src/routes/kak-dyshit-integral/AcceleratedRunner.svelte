<script>
	import '#lib/styles/widget.scss';

	const W = 580;
	const H = 256;

	const LEFT_X = 48;
	const LEFT_W = 224;
	const RIGHT_X = 332;
	const RIGHT_W = 224;

	const PLOT_Y = 34;
	const PLOT_H = 176;

	// Единицы измерения: время 0..1 ч, скорость 0..10 км/ч, путь 0..5 км
	const MAX_T = 1.0;
	const MAX_V = 10;
	const MAX_S = 5;

	let accel = $state(8); // ускорение a, км/ч² (2..10)
	let t0 = $state(0.0); // начало интервала, ч
	let t1 = $state(1.0); // конец интервала, ч

	function updateT0(val) {
		const num = Number(val);
		t0 = num;
		if (t1 <= t0 + 0.1) {
			t1 = Math.min(MAX_T, Number((t0 + 0.1).toFixed(1)));
		}
	}

	function updateT1(val) {
		const num = Number(val);
		t1 = num;
		if (t0 >= t1 - 0.1) {
			t0 = Math.max(0, Number((t1 - 0.1).toFixed(1)));
		}
	}

	// Вычисляемые физические величины
	const v0 = $derived(accel * t0);
	const v1 = $derived(accel * t1);
	const s0 = $derived(0.5 * accel * t0 * t0);
	const s1 = $derived(0.5 * accel * t1 * t1);
	const ds = $derived(s1 - s0);
	const isTriangle = $derived(t0 === 0);

	// Геометрия левого графика: парабола пути s(t) = a * t² / 2
	const pathGeom = $derived.by(() => {
		const toX = (t) => LEFT_X + (t / MAX_T) * LEFT_W;
		const toY = (s) => PLOT_Y + PLOT_H - (s / MAX_S) * PLOT_H;

		// Ломаная из 40 сегментов для гладкой параболы
		let pts = '';
		const steps = 40;
		for (let i = 0; i <= steps; i += 1) {
			const t = (i / steps) * MAX_T;
			const s = 0.5 * accel * t * t;
			pts += `${toX(t).toFixed(1)},${toY(s).toFixed(1)} `;
		}

		// Отрезок касательной в точке t1 (показывает мгновенную крутизну = скорость v1)
		const tanHalfDt = 0.22;
		const tA = Math.max(0, t1 - tanHalfDt);
		const tB = Math.min(MAX_T, t1 + tanHalfDt);
		const sA = s1 + v1 * (tA - t1);
		const sB = s1 + v1 * (tB - t1);

		const yTicks = Array(0, 1, 2, 3, 4, 5);
		const yGrid = Array();
		for (let i = 0; i < yTicks.length; i += 1) {
			yGrid.push({ val: yTicks[i], y: toY(yTicks[i]) });
		}

		const xTicks = Array(0, 0.2, 0.4, 0.6, 0.8, 1.0);
		const xGrid = Array();
		for (let i = 0; i < xTicks.length; i += 1) {
			xGrid.push({ val: xTicks[i].toFixed(1), x: toX(xTicks[i]) });
		}

		return {
			pts: pts.trim(),
			x0: toX(t0),
			y0: toY(s0),
			x1: toX(t1),
			y1: toY(s1),
			baseY: toY(0),
			tanX1: toX(tA),
			tanY1: toY(Math.max(0, sA)),
			tanX2: toX(tB),
			tanY2: toY(Math.min(MAX_S, sB)),
			yGrid,
			xGrid
		};
	});

	// Геометрия правого графика: наклонная прямая скорости v(t) = a * t
	const speedGeom = $derived.by(() => {
		const toX = (t) => RIGHT_X + (t / MAX_T) * RIGHT_W;
		const toY = (v) => PLOT_Y + PLOT_H - (v / MAX_V) * PLOT_H;

		const xStart = toX(0);
		const yStart = toY(0);
		const xMax = toX(MAX_T);
		const yMax = toY(accel * MAX_T);

		const x0 = toX(t0);
		const y0 = toY(v0);
		const x1 = toX(t1);
		const y1 = toY(v1);
		const baseY = toY(0);

		// Многоугольник площади под графиком: треугольник (если t0=0) или трапеция
		const polyPoints = `${x0.toFixed(1)},${baseY.toFixed(1)} ${x0.toFixed(1)},${y0.toFixed(1)} ${x1.toFixed(1)},${y1.toFixed(1)} ${x1.toFixed(1)},${baseY.toFixed(1)}`;

		const yTicks = Array(0, 2, 4, 6, 8, 10);
		const yGrid = Array();
		for (let i = 0; i < yTicks.length; i += 1) {
			yGrid.push({ val: yTicks[i], y: toY(yTicks[i]) });
		}

		const xTicks = Array(0, 0.2, 0.4, 0.6, 0.8, 1.0);
		const xGrid = Array();
		for (let i = 0; i < xTicks.length; i += 1) {
			xGrid.push({ val: xTicks[i].toFixed(1), x: toX(xTicks[i]) });
		}

		return {
			xStart,
			yStart,
			xMax,
			yMax,
			x0,
			y0,
			x1,
			y1,
			baseY,
			polyPoints,
			yGrid,
			xGrid
		};
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Ускорение a: <b>{accel} км/ч²</b></span>
			<input type="range" min="2" max="10" step="1" bind:value={accel} />
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">От t₀ = <b>{t0.toFixed(1)} ч</b></span>
			<input
				type="range"
				min="0"
				max="0.8"
				step="0.1"
				value={t0}
				oninput={(e) => updateT0(e.currentTarget.value)}
			/>
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">До t₁ = <b>{t1.toFixed(1)} ч</b></span>
			<input
				type="range"
				min="0.2"
				max="1.0"
				step="0.1"
				value={t1}
				oninput={(e) => updateT1(e.currentTarget.value)}
			/>
		</div>

		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				onclick={() => {
					accel = 8;
					t0 = 0;
					t1 = 1;
				}}
			>
				Сброс (треугольник)
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Сравнение параболы пути и треугольника скорости при равноускоренном движении"
		>
			<!-- ЛЕВЫЙ ГРАФИК: ПАРАБОЛА ПУТИ s(t) -->
			<text
				x={LEFT_X + LEFT_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				1. Первообразная: парабола s(t) = a·t² / 2
			</text>

			<rect
				x={LEFT_X}
				y={PLOT_Y}
				width={LEFT_W}
				height={PLOT_H}
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			{#each pathGeom.yGrid as yg}
				<line
					x1={LEFT_X}
					y1={yg.y}
					x2={LEFT_X + LEFT_W}
					y2={yg.y}
					stroke="var(--w-border-subtle)"
					stroke-width="1"
				/>
				<text
					x={LEFT_X - 5}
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
					font-size="7.8"
				>
					{xg.val}
				</text>
			{/each}

			<text
				x={LEFT_X - 24}
				y={PLOT_Y + PLOT_H / 2}
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
				transform="rotate(-90, {LEFT_X - 24}, {PLOT_Y + PLOT_H / 2})"
			>
				Путь s (км)
			</text>

			<!-- Пунктирные проекции точек t0 и t1 -->
			<line
				x1={pathGeom.x0}
				y1={pathGeom.y0}
				x2={pathGeom.x0}
				y2={pathGeom.baseY}
				stroke="var(--w-text-dim)"
				stroke-width="1"
				stroke-dasharray="2,2"
			/>
			<line
				x1={pathGeom.x1}
				y1={pathGeom.y1}
				x2={pathGeom.x1}
				y2={pathGeom.baseY}
				stroke="var(--w-text-dim)"
				stroke-width="1"
				stroke-dasharray="2,2"
			/>

			<!-- Парабола пути -->
			<polyline
				points={pathGeom.pts}
				fill="none"
				stroke="var(--w-accent)"
				stroke-width="2.6"
			/>

			<!-- Касательная в точке t1 (мгновенная крутизна = скорость v1) -->
			<line
				x1={pathGeom.tanX1}
				y1={pathGeom.tanY1}
				x2={pathGeom.tanX2}
				y2={pathGeom.tanY2}
				stroke="#22c55e"
				stroke-width="1.6"
				stroke-dasharray="4,2"
			/>

			<!-- Точки на параболе -->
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
				fill="#22c55e"
				stroke="var(--w-bg-stage)"
				stroke-width="1.3"
			/>

			<text
				x={LEFT_X + LEFT_W / 2}
				y="242"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
			>
				Прирост пути Δs = {s1.toFixed(2)} − {s0.toFixed(2)} = {ds.toFixed(2)} км
			</text>

			<!-- ПРАВЫЙ ГРАФИК: НАКЛОННАЯ СКОРОСТЬ v(t) И ТРЕУГОЛЬНИК/ТРАПЕЦИЯ -->
			<text
				x={RIGHT_X + RIGHT_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				2. Производная: скорость v(t) = {accel}·t
			</text>

			<rect
				x={RIGHT_X}
				y={PLOT_Y}
				width={RIGHT_W}
				height={PLOT_H}
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			{#each speedGeom.yGrid as yg}
				<line
					x1={RIGHT_X}
					y1={yg.y}
					x2={RIGHT_X + RIGHT_W}
					y2={yg.y}
					stroke="var(--w-border-subtle)"
					stroke-width="1"
				/>
				<text
					x={RIGHT_X - 5}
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
					font-size="7.8"
				>
					{xg.val}
				</text>
			{/each}

			<text
				x={RIGHT_X - 24}
				y={PLOT_Y + PLOT_H / 2}
				text-anchor="middle"
				fill="#38bdf8"
				font-size="8.2"
				transform="rotate(-90, {RIGHT_X - 24}, {PLOT_Y + PLOT_H / 2})"
			>
				Скорость v (км/ч)
			</text>

			<!-- Площадь треугольника или трапеции -->
			<polygon
				points={speedGeom.polyPoints}
				fill="var(--w-accent)"
				fill-opacity="0.24"
				stroke="var(--w-accent)"
				stroke-width="1.2"
				stroke-dasharray="3,2"
			/>

			<!-- Вертикальные границы t0 и t1 -->
			<line
				x1={speedGeom.x0}
				y1={speedGeom.y0}
				x2={speedGeom.x0}
				y2={speedGeom.baseY}
				stroke="var(--w-text-muted)"
				stroke-width="1.2"
			/>
			<line
				x1={speedGeom.x1}
				y1={speedGeom.y1}
				x2={speedGeom.x1}
				y2={speedGeom.baseY}
				stroke="var(--w-text-muted)"
				stroke-width="1.2"
			/>

			<!-- Наклонная линия скорости v(t) = a * t -->
			<line
				x1={speedGeom.xStart}
				y1={speedGeom.yStart}
				x2={speedGeom.xMax}
				y2={speedGeom.yMax}
				stroke="#38bdf8"
				stroke-width="2.6"
			/>

			<circle
				cx={speedGeom.x1}
				cy={speedGeom.y1}
				r="4"
				fill="#22c55e"
				stroke="var(--w-bg-stage)"
				stroke-width="1.3"
			/>

			<text
				x={RIGHT_X + RIGHT_W / 2}
				y="242"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
			>
				Площадь ({isTriangle ? 'треугольник' : 'трапеция'}) = {ds.toFixed(2)} км
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>От прямоугольника к треугольнику:</b> при ускорении <b>{accel} км/ч²</b> скорость за время от <b>{t0.toFixed(1)} ч</b> до <b>{t1.toFixed(1)} ч</b> вырастает с <b>{v0.toFixed(1)} км/ч</b> до <b>{v1.toFixed(1)} км/ч</b> (не превышая 10 км/ч). На левом графике зелёная касательная показывает мгновенную крутизну параболы, а на правом площадь {isTriangle ? 'треугольника' : 'трапеции'} под наклонной линией скорости даёт тот же самый путь: <b>{ds.toFixed(2)} км</b>.
		</div>
	</div>
</div>
