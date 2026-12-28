<script>
	import '#lib/styles/widget.scss';

	const W = 580;
	const H = 250;

	const LEFT_X = 48;
	const LEFT_W = 224;
	const RIGHT_X = 332;
	const RIGHT_W = 224;

	const PLOT_Y = 34;
	const PLOT_H = 172;

	const MAX_T = 10;
	const MAX_P = 120;
	const MAX_F = 110;
	const TARGET_P = 100;

	const toXL = (t) => LEFT_X + (t / MAX_T) * LEFT_W;
	const toYL = (p) => PLOT_Y + PLOT_H - (p / MAX_P) * PLOT_H;

	const toXR = (t) => RIGHT_X + (t / MAX_T) * RIGHT_W;
	const toYR = (f) => PLOT_Y + PLOT_H - (f / MAX_F) * PLOT_H;

	const yTicksL = Array(0, 25, 50, 75, 100);
	const yGridL = Array();
	for (let i = 0; i < yTicksL.length; i += 1) {
		yGridL.push({ val: yTicksL[i], y: toYL(yTicksL[i]) });
	}

	const yTicksR = Array(0, 25, 50, 75, 100);
	const yGridR = Array();
	for (let i = 0; i < yTicksR.length; i += 1) {
		yGridR.push({ val: yTicksR[i], y: toYR(yTicksR[i]) });
	}

	const xTicks = Array(0, 2, 4, 6, 8, 10);
	const xGridL = Array();
	const xGridR = Array();
	for (let i = 0; i < xTicks.length; i += 1) {
		xGridL.push({ val: xTicks[i], x: toXL(xTicks[i]) });
		xGridR.push({ val: xTicks[i], x: toXR(xTicks[i]) });
	}

	const ringers = Array(
		{
			name: 'Вакула',
			force: 100,
			time: 1,
			color: '#f59e0b',
			labelX: toXR(1) + 5,
			labelY: toYR(100) + 10
		},
		{
			name: 'О. Кондрат',
			force: 25,
			time: 4,
			color: '#38bdf8',
			labelX: toXR(4) + 5,
			labelY: toYR(25) - 4
		},
		{
			name: 'Микитка',
			force: 10,
			time: 10,
			color: '#a855f7',
			labelX: toXR(7.2),
			labelY: toYR(10) - 4
		}
	);
</script>
<div class="z-widget">
	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Сравнение первообразной размаха колокола и трёх горизонталей силы для Вакулы, отца Кондрата и Микитки"
		>
			<!-- ЛЕВЫЙ ГРАФИК: ПЕРВООБРАЗНАЯ -->
			<text
				x={LEFT_X + LEFT_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				1. Первообразная: накопленный размах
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
				x={LEFT_X - 27}
				y={PLOT_Y + PLOT_H / 2}
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
				transform="rotate(-90, {LEFT_X - 27}, {PLOT_Y + PLOT_H / 2})"
			>
				Размах / импульс
			</text>

			<!-- Порог звона = 100 -->
			<line
				x1={LEFT_X}
				y1={toYL(TARGET_P)}
				x2={LEFT_X + LEFT_W}
				y2={toYL(TARGET_P)}
				stroke="#22c55e"
				stroke-width="1.2"
				stroke-dasharray="4,3"
			/>
			<text
				x={LEFT_X + LEFT_W - 4}
				y={toYL(TARGET_P) - 4}
				text-anchor="end"
				fill="#22c55e"
				font-size="7.8"
				font-weight="700"
			>
				Удар языка (100)
			</text>

			<!-- Пунктирные траектории Вакулы и Микитки -->
			<line
				x1={toXL(0)}
				y1={toYL(0)}
				x2={toXL(1)}
				y2={toYL(100)}
				stroke="#f59e0b"
				stroke-width="1.5"
				stroke-dasharray="3,2"
			/>
			<line
				x1={toXL(0)}
				y1={toYL(0)}
				x2={toXL(10)}
				y2={toYL(100)}
				stroke="#a855f7"
				stroke-width="1.5"
				stroke-dasharray="3,2"
			/>

			<!-- Основная эталонная линия отца Кондрата -->
			<line
				x1={toXL(0)}
				y1={toYL(0)}
				x2={toXL(4)}
				y2={toYL(100)}
				stroke="#38bdf8"
				stroke-width="2.6"
			/>
			<circle
				cx={toXL(4)}
				cy={toYL(100)}
				r="4"
				fill="#38bdf8"
				stroke="var(--w-bg-stage)"
				stroke-width="1.3"
			/>
			<text
				x={toXL(4) + 6}
				y={toYL(100) + 12}
				text-anchor="start"
				fill="#38bdf8"
				font-size="8"
				font-weight="700"
			>
				Эталон (о. Кондрат)
			</text>

			<text
				x={LEFT_X + LEFT_W / 2}
				y="238"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
			>
				Ось времени (качки раскачки t)
			</text>

			<!-- ПРАВЫЙ ГРАФИК: ТРИ ГОРИЗОНТАЛИ ПРОИЗВОДНОЙ -->
			<text
				x={RIGHT_X + RIGHT_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				2. Производная: три уровня силы F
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
				x={RIGHT_X - 27}
				y={PLOT_Y + PLOT_H / 2}
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
				transform="rotate(-90, {RIGHT_X - 27}, {PLOT_Y + PLOT_H / 2})"
			>
				Сила F
			</text>

			<!-- Три прямоугольника равной площади (100) -->
			{#each ringers as r}
				<rect
					x={toXR(0)}
					y={toYR(r.force)}
					width={toXR(r.time) - toXR(0)}
					height={toYR(0) - toYR(r.force)}
					fill={r.color}
					fill-opacity="0.18"
					stroke={r.color}
					stroke-width="1.2"
					stroke-dasharray="3,2"
				/>
				<line
					x1={toXR(0)}
					y1={toYR(r.force)}
					x2={toXR(r.time)}
					y2={toYR(r.force)}
					stroke={r.color}
					stroke-width="2.6"
				/>
				<text
					x={r.labelX}
					y={r.labelY}
					text-anchor="start"
					fill={r.color}
					font-size="8"
					font-weight="700"
				>
					{r.name} ({r.force}×{r.time})
				</text>
			{/each}

			<text
				x={RIGHT_X + RIGHT_W / 2}
				y="238"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
			>
				Площади всех трёх фигур равны: S = 100
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>Единство картин:</b> слева — эталонный рост размаха у отца Кондрата (пунктиром — более крутой подъём Вакулы и пологий Микитки). Справа на той же оси времени лежат три горизонтальные прямые силы: <b>башня Вакулы</b> ($100 \times 1$), <b>квадрат отца Кондрата</b> ($25 \times 4$) и <b>забор Микитки</b> ($10 \times 10$). Площадь под каждой из них даёт один и тот же звон.
		</div>
	</div>
</div>
