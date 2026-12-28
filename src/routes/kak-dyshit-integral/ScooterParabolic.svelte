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

	const MAX_T = 5;
	const MAX_S = 16;
	const MAX_V = 6;

	let mode = $state('kick');

	const toXL = (t) => LEFT_X + (t / MAX_T) * LEFT_W;
	const toYL = (s) => PLOT_Y + PLOT_H - (s / MAX_S) * PLOT_H;

	const toXR = (t) => RIGHT_X + (t / MAX_T) * RIGHT_W;
	const toYR = (v) => PLOT_Y + PLOT_H - (v / MAX_V) * PLOT_H;

	const yTicksL = Array(0, 5, 10, 15);
	const yGridL = Array();
	for (let i = 0; i < yTicksL.length; i += 1) {
		yGridL.push({ val: yTicksL[i], y: toYL(yTicksL[i]) });
	}

	const yTicksR = Array(0, 1, 2, 3, 4, 5);
	const yGridR = Array();
	for (let i = 0; i < yTicksR.length; i += 1) {
		yGridR.push({ val: yTicksR[i], y: toYR(yTicksR[i]) });
	}

	const xGridL = Array();
	const xGridR = Array();
	for (let t = 0; t <= MAX_T; t += 1) {
		xGridL.push({ val: t, x: toXL(t) });
		xGridR.push({ val: t, x: toXR(t) });
	}

	const kickData = $derived.by(() => {
		const cumS = Array(0, 1, 3, 6, 10, 15);
		let polyPts = '';
		const dots = Array();
		for (let t = 0; t <= 5; t += 1) {
			const px = toXL(t);
			const py = toYL(cumS[t]);
			polyPts += `${px.toFixed(1)},${py.toFixed(1)} `;
			dots.push({ t, s: cumS[t], x: px, y: py });
		}

		const bars = Array();
		for (let i = 0; i < 5; i += 1) {
			const v = i + 1;
			const bx = toXR(i);
			const bw = toXR(i + 1) - bx;
			const by = toYR(v);
			const bh = toYR(0) - by;
			bars.push({ v, x: bx, y: by, w: bw, h: bh });
		}

		return {
			polyPts: polyPts.trim(),
			dots,
			bars
		};
	});

	const electricData = $derived.by(() => {
		let paraPts = '';
		const steps = 40;
		for (let i = 0; i <= steps; i += 1) {
			const t = (i / steps) * MAX_T;
			const s = 0.5 * t * t;
			paraPts += `${toXL(t).toFixed(1)},${toYL(s).toFixed(1)} `;
		}

		const dots = Array();
		for (let t = 1; t <= 5; t += 1) {
			const s = 0.5 * t * t;
			dots.push({ t, s, x: toXL(t), y: toYL(s) });
		}

		const triPoints = `${toXR(0).toFixed(1)},${toYR(0).toFixed(1)} ${toXR(5).toFixed(1)},${toYR(5).toFixed(1)} ${toXR(5).toFixed(1)},${toYR(0).toFixed(1)}`;

		return {
			paraPts: paraPts.trim(),
			dots,
			triPoints,
			x0: toXR(0),
			y0: toYR(0),
			x5: toXR(5),
			y5: toYR(5)
		};
	});
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				class:active={mode === 'kick'}
				onclick={() => (mode = 'kick')}
			>
				1. Обычный самокат (толчки раз в 1 с)
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={mode === 'electric'}
				onclick={() => (mode = 'electric')}
			>
				2. Электросамокат (плавный разгон)
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Сравнение графиков пути и скорости для обычного самоката и электросамоката"
		>
			<!-- ЛЕВЫЙ ГРАФИК: НАКОПЛЕННЫЙ ПУТЬ s(t) -->
			<text
				x={LEFT_X + LEFT_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				{mode === 'kick' ? '1. Путь: ломаная 1, 3, 6, 10, 15 м' : '1. Путь: гладкая парабола s = t² / 2'}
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

			{#each yGridL as yg}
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

			{#each xGridL as xg}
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
					{xg.val} с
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
				Путь s (м)
			</text>

			<!-- Эталонная прямая равномерного хода (1, 2, 3, 4, 5 м) для сравнения -->
			<line
				x1={toXL(0)}
				y1={toYL(0)}
				x2={toXL(5)}
				y2={toYL(5)}
				stroke="var(--w-text-dim)"
				stroke-width="1.2"
				stroke-dasharray="3,3"
			/>
			<text
				x={toXL(4.8)}
				y={toYL(5) + 12}
				text-anchor="end"
				fill="var(--w-text-dim)"
				font-size="7.4"
			>
				Без разгона (5 м)
			</text>

			{#if mode === 'kick'}
				<polyline
					points={kickData.polyPts}
					fill="none"
					stroke="var(--w-accent)"
					stroke-width="2.5"
				/>
				{#each kickData.dots as d}
					<circle
						cx={d.x}
						cy={d.y}
						r="3.8"
						fill="var(--w-accent)"
						stroke="var(--w-bg-stage)"
						stroke-width="1.2"
					/>
					{#if d.t > 0}
						<text
							x={d.x - 4}
							y={d.y - 7}
							text-anchor="middle"
							fill="var(--w-text-main)"
							font-size="7.8"
							font-weight="700"
						>
							{d.s}
						</text>
					{/if}
				{/each}
			{:else}
				<polyline
					points={electricData.paraPts}
					fill="none"
					stroke="var(--w-accent)"
					stroke-width="2.6"
				/>
				{#each electricData.dots as d}
					<circle
						cx={d.x}
						cy={d.y}
						r="3.8"
						fill="var(--w-accent)"
						stroke="var(--w-bg-stage)"
						stroke-width="1.2"
					/>
					<text
						x={d.x - 5}
						y={d.y - 7}
						text-anchor="middle"
						fill="var(--w-text-main)"
						font-size="7.6"
						font-weight="700"
					>
						{d.s}
					</text>
				{/each}
			{/if}

			<text
				x={LEFT_X + LEFT_W / 2}
				y="242"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
			>
				{mode === 'kick' ? 'Итого за 5 с: 1 + 2 + 3 + 4 + 5 = 15 м' : 'Итого за 5 с: 5² / 2 = 12.5 м'}
			</text>

			<!-- ПРАВЫЙ ГРАФИК: СКОРОСТЬ v(t) И ПЛОЩАДЬ -->
			<text
				x={RIGHT_X + RIGHT_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				{mode === 'kick' ? '2. Скорость: лесенка 1..5 м/с' : '2. Скорость: прямая v = t (треугольник)'}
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

			{#each yGridR as yg}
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

			{#each xGridR as xg}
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
					{xg.val} с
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
				Скорость v (м/с)
			</text>

			{#if mode === 'kick'}
				{#each kickData.bars as b}
					<rect
						x={b.x}
						y={b.y}
						width={b.w}
						height={b.h}
						fill="#38bdf8"
						fill-opacity="0.22"
						stroke="#38bdf8"
						stroke-width="1.4"
					/>
					<text
						x={b.x + b.w * 0.5}
						y={b.y + b.h * 0.5 + 3}
						text-anchor="middle"
						fill="var(--w-text-main)"
						font-size="8.2"
						font-weight="700"
					>
						{b.v}
					</text>
				{/each}
			{:else}
				<polygon
					points={electricData.triPoints}
					fill="#38bdf8"
					fill-opacity="0.22"
					stroke="#38bdf8"
					stroke-width="1.3"
					stroke-dasharray="3,2"
				/>
				<line
					x1={electricData.x0}
					y1={electricData.y0}
					x2={electricData.x5}
					y2={electricData.y5}
					stroke="#38bdf8"
					stroke-width="2.6"
				/>
				<text
					x={toXR(3.4)}
					y={toYR(1.6)}
					text-anchor="middle"
					fill="var(--w-text-main)"
					font-size="8.8"
					font-weight="700"
				>
					S = ½ × 5 × 5 = 12.5 м
				</text>
			{/if}

			<text
				x={RIGHT_X + RIGHT_W / 2}
				y="242"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
			>
				{mode === 'kick'
					? 'Площадь ступенек = 15 м (треугольник + 5 зубчиков)'
					: 'Зубчики исчезли: остался чистый треугольник 12.5 м'}
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			{#if mode === 'kick'}
				<b>Обычный самокат:</b> каждый толчок в начале секунды мгновенно поднимает скорость на 1 м/с. Из-за этих пяти «лишних» треугольных зубчиков над диагональю самокат проезжает за 5 секунд <b>15 м</b> вместо <b>12.5 м</b>.
			{:else}
				<b>Электросамокат:</b> мотор тянет непрерывно с ускорением 1 м/с². Ступеньки исчезают, площадь под скоростью становится чистым треугольником (12.5 м), а линия пути — точной <b>параболой</b> s = at²/2.
			{/if}
		</div>
	</div>
</div>
