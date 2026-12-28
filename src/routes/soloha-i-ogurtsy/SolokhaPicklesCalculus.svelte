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

	const MAX_N = 7;
	const MAX_BRINE = 1000;
	const MAX_SENS = 3.5;

	const toXL = (n) => LEFT_X + (n / MAX_N) * LEFT_W;
	const toYL = (ml) => PLOT_Y + PLOT_H - (ml / MAX_BRINE) * PLOT_H;

	const toXR = (n) => RIGHT_X + (n / MAX_N) * RIGHT_W;
	const toYR = (s) => PLOT_Y + PLOT_H - (s / MAX_SENS) * PLOT_H;

	const yTicksL = Array(0, 200, 400, 600, 800, 1000);
	const yGridL = Array();
	for (let i = 0; i < yTicksL.length; i += 1) {
		yGridL.push({ val: yTicksL[i], y: toYL(yTicksL[i]) });
	}

	const yTicksR = Array(0, 1, 2, 3);
	const yGridR = Array();
	for (let i = 0; i < yTicksR.length; i += 1) {
		yGridR.push({ val: yTicksR[i], y: toYR(yTicksR[i]) });
	}

	const xGridL = Array();
	const xGridR = Array();
	for (let n = 0; n <= MAX_N; n += 1) {
		xGridL.push({ val: n, x: toXL(n) });
		xGridR.push({ val: n, x: toXR(n) });
	}

	const guests = Array(
		{
			name: 'Дьяк',
			sens: 3,
			pickles: 2,
			color: '#f59e0b',
			labelX: toXR(2) + 5,
			labelY: toYR(3) + 8
		},
		{
			name: 'Голова',
			sens: 2,
			pickles: 3,
			color: '#38bdf8',
			labelX: toXR(3) + 5,
			labelY: toYR(2) + 8
		},
		{
			name: 'Чуб',
			sens: 1,
			pickles: 6,
			color: '#a855f7',
			labelX: toXR(4.1),
			labelY: toYR(1) - 5
		}
	);
</script>
<div class="z-widget">
	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Сравнение убывающей концентрации рассола в банках Солохи и трёх уровней восприятия гостей"
		>
			<!-- ЛЕВЫЙ ГРАФИК: ПАДЕНИЕ КОНЦЕНТРАЦИИ СОЛИ -->
			<text
				x={LEFT_X + LEFT_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				1. Опыт Солохи: крепость рассола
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
					font-size="7.8"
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
					{xg.val}
				</text>
			{/each}

			<text
				x={LEFT_X - 30}
				y={PLOT_Y + PLOT_H / 2}
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
				transform="rotate(-90, {LEFT_X - 30}, {PLOT_Y + PLOT_H / 2})"
			>
				Рассол в банке (мл)
			</text>

			<!-- Убывающая прямая от 1 до 6 огурцов -->
			<line
				x1={toXL(0)}
				y1={toYL(1000)}
				x2={toXL(7)}
				y2={toYL(300)}
				stroke="var(--w-accent)"
				stroke-width="2.5"
			/>

			<!-- Отметки банок Дьяка (1 ог.), Головы (3 ог.) и Чуба (6 ог.) -->
			<circle
				cx={toXL(1)}
				cy={toYL(900)}
				r="4"
				fill="#f59e0b"
				stroke="var(--w-bg-stage)"
				stroke-width="1.3"
			/>
			<text
				x={toXL(1) + 6}
				y={toYL(900) - 3}
				text-anchor="start"
				fill="#f59e0b"
				font-size="7.8"
				font-weight="700"
			>
				900 мл (1 ог.)
			</text>

			<circle
				cx={toXL(3)}
				cy={toYL(700)}
				r="4"
				fill="#38bdf8"
				stroke="var(--w-bg-stage)"
				stroke-width="1.3"
			/>
			<text
				x={toXL(3) + 6}
				y={toYL(700) - 3}
				text-anchor="start"
				fill="#38bdf8"
				font-size="7.8"
				font-weight="700"
			>
				700 мл (3 ог.)
			</text>

			<circle
				cx={toXL(6)}
				cy={toYL(400)}
				r="4"
				fill="#a855f7"
				stroke="var(--w-bg-stage)"
				stroke-width="1.3"
			/>
			<text
				x={toXL(6) - 6}
				y={toYL(400) + 12}
				text-anchor="end"
				fill="#a855f7"
				font-size="7.8"
				font-weight="700"
			>
				400 мл (6 ог.)
			</text>

			<text
				x={LEFT_X + LEFT_W / 2}
				y="238"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
			>
				Количество огурцов (шт.)
			</text>

			<!-- ПРАВЫЙ ГРАФИК: ТРИ ГОРИЗОНТАЛИ ДЕГУСТАТОРОВ -->
			<text
				x={RIGHT_X + RIGHT_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				2. Дегустация: три уровня вкуса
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
					{xg.val}
				</text>
			{/each}

			<text
				x={RIGHT_X - 24}
				y={PLOT_Y + PLOT_H / 2}
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
				transform="rotate(-90, {RIGHT_X - 24}, {PLOT_Y + PLOT_H / 2})"
			>
				Чувствительность
			</text>

			<!-- Три прямоугольника равного счастья (площадь = 6) -->
			{#each guests as g}
				<rect
					x={toXR(0)}
					y={toYR(g.sens)}
					width={toXR(g.pickles) - toXR(0)}
					height={toYR(0) - toYR(g.sens)}
					fill={g.color}
					fill-opacity="0.18"
					stroke={g.color}
					stroke-width="1.2"
					stroke-dasharray="3,2"
				/>
				<line
					x1={toXR(0)}
					y1={toYR(g.sens)}
					x2={toXR(g.pickles)}
					y2={toYR(g.sens)}
					stroke={g.color}
					stroke-width="2.6"
				/>
				<text
					x={g.labelX}
					y={g.labelY}
					text-anchor="start"
					fill={g.color}
					font-size="8"
					font-weight="700"
				>
					{g.name} ({g.sens}×{g.pickles})
				</text>
			{/each}

			<text
				x={RIGHT_X + RIGHT_W / 2}
				y="238"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
			>
				Номер банки (число огурцов в ней) — порог распознавания S = 6
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>Общая ось — количество огурцов:</b> слева показано, как убывает крепость рассола в банках Солохи по мере добавления огурцов; справа — три горизонтали восприятия гостей. <b>Дьяк</b> ($3 \times 2$), <b>Голова</b> ($2 \times 3$) и <b>Чуб</b> ($1 \times 6$) набирают один и тот же интеграл удовольствия ($S = 6$).
		</div>
	</div>
</div>
