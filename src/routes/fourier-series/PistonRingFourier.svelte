<script>
	import '#lib/styles/widget.scss';

	const W = 580;
	const H = 290;

	// Левая панель: чертёж кольца и цилиндра
	const CX = 158;
	const CY = 146;
	const R_CYL = 84; // радиус калибра 150 мм в пикселях

	// Правая панель: развёртка эпюры давления и гармоник по углу
	const PLOT_X = 312;
	const PLOT_Y = 38;
	const PLOT_W = 248;
	const PLOT_H = 186;
	const MID_Y = PLOT_Y + PLOT_H * 0.56;

	let useHarm2 = $state(true); // 2-я гармоника (овал)
	let useHarm3 = $state(true); // 3-я гармоника (груша / асимметрия)
	let useHarm4 = $state(true); // 4-я гармоника (точная доводка)
	let springGain = $state(1.0); // запас упругости (разведение замка)
	let inCylinder = $state(false); // режим: свободное или сжато в цилиндре 150 мм

	const ringModel = $derived.by(() => {
		const steps = 180;
		// Угол phi = 0 — спинка (слева, -X), phi = +-PI — замок (справа, +X)
		// Зазор в замке в свободном состоянии зависит от springGain
		const gapHalfAngle = inCylinder ? 0.025 : 0.04 + 0.14 * springGain;

		// Коэффициенты гармоник Фурье для свободной формы (в долях от радиуса)
		const a2 = useHarm2 ? 0.135 * springGain : 0;
		const a3 = useHarm3 ? 0.042 * springGain : 0;
		const a4 = useHarm4 ? 0.014 * springGain : 0;
		// Базовое расширение свободного кольца
		const a0 = 0.085 * springGain;

		let ringPts = '';
		let pressureRingPts = '';
		let harm2Pts = '';
		let harm3Pts = '';
		let pressGraphPts = '';

		let minPress = 999;
		let maxPress = 0;

		for (let i = 0; i <= steps; i += 1) {
			// Идём от верхнего края замка через спинку (0) к нижнему краю замка
			const t = i / steps;
			const phi = -Math.PI + gapHalfAngle + t * (2 * Math.PI - 2 * gapHalfAngle);

			// Отклонение в свободном виде (сумма гармоник Фурье)
			const d2 = a2 * Math.cos(2 * phi);
			const d3 = a3 * Math.cos(3 * phi);
			const d4 = a4 * Math.cos(4 * phi);

			// У замка (|phi| -> PI) отклонение плавно сводится к кривизне цилиндра
			const lockTaper = 0.5 * (1 + Math.cos(phi)); // 1 на спинке, 0 у замка
			const freeRadialOffset = (a0 * lockTaper + d2 + d3 + d4) * R_CYL;

			// Текущий радиус кольца на чертеже
			const rDraw = inCylinder ? R_CYL - 2.2 : R_CYL + freeRadialOffset;

			// Экранный угол: phi = 0 слева (-X), phi = PI справа (+X, замок)
			const screenAngle = Math.PI - phi;
			const rx = CX + rDraw * Math.cos(screenAngle);
			const ry = CY - rDraw * Math.sin(screenAngle);
			ringPts += `${rx.toFixed(1)},${ry.toFixed(1)} `;

			// Расчёт радиального давления при установке в цилиндр:
			// Идеальное давление = 1.0 (когда включены все гармоники)
			const idealOffset = (0.085 * lockTaper + 0.135 * Math.cos(2 * phi) + 0.042 * Math.cos(3 * phi) + 0.014 * Math.cos(4 * phi)) * springGain;
			const actualOffset = (a0 * lockTaper + d2 + d3 + d4);
			// Разница кривизны даёт перекос давления на стенку
			const press = Math.max(0, 1.0 + 4.8 * (actualOffset - idealOffset) / Math.max(0.4, springGain));

			if (press < minPress) minPress = press;
			if (press > maxPress) maxPress = press;

			// Эпюра давления вокруг цилиндра (при сжатии)
			const rPress = R_CYL + 5 + press * 18;
			const px = CX + rPress * Math.cos(screenAngle);
			const py = CY - rPress * Math.sin(screenAngle);
			pressureRingPts += `${px.toFixed(1)},${py.toFixed(1)} `;

			// Правый график: развёртка от спинки (0) до замка (180°)
			if (phi >= 0) {
				const u = phi / Math.PI; // 0 = спинка, 1 = замок
				const gx = PLOT_X + u * PLOT_W;

				const yP = MID_Y - (press - 1.0) * 58;
				pressGraphPts += `${gx.toFixed(1)},${yP.toFixed(1)} `;

				const yH2 = MID_Y - (d2 / 0.16) * 52;
				harm2Pts += `${gx.toFixed(1)},${yH2.toFixed(1)} `;

				const yH3 = MID_Y - (d3 / 0.16) * 52;
				harm3Pts += `${gx.toFixed(1)},${yH3.toFixed(1)} `;
			}
		}

		const isUniform = useHarm2 && useHarm3 && useHarm4;

		return {
			ringPts: ringPts.trim(),
			pressureRingPts: pressureRingPts.trim(),
			harm2Pts: harm2Pts.trim(),
			harm3Pts: harm3Pts.trim(),
			pressGraphPts: pressGraphPts.trim(),
			isUniform,
			spreadPct: Math.round(((maxPress - minPress) / 1.0) * 100)
		};
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				class:active={!inCylinder}
				onclick={() => (inCylinder = false)}
			>
				Свободное кольцо
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={inCylinder}
				onclick={() => (inCylinder = true)}
			>
				Вставить в цилиндр 150 мм
			</button>
		</div>

		<div class="z-widget-group">
			<label class="z-widget-check cold">
				<input type="checkbox" bind:checked={useHarm2} />
				cos 2φ (овал)
			</label>
			<label class="z-widget-check hot">
				<input type="checkbox" bind:checked={useHarm3} />
				cos 3φ («груша»)
			</label>
			<label class="z-widget-check">
				<input type="checkbox" bind:checked={useHarm4} />
				cos 4φ
			</label>
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Упругость: <b>{Math.round(springGain * 100)}%</b></span>
			<input type="range" min="0.5" max="1.4" step="0.05" bind:value={springGain} />
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Геометрия поршневого кольца и разложение её кривизны в ряд Фурье"
		>
			<!-- ЛЕВАЯ ПАНЕЛЬ: ГЕОМЕТРИЯ КОЛЬЦА И КАЛИБР 150 ММ -->
			<text
				x={CX}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				1. Профиль кольца и калибр Ø150 мм
			</text>

			<!-- Крест осей калибра -->
			<line
				x1={CX - R_CYL - 24}
				y1={CY}
				x2={CX + R_CYL + 24}
				y2={CY}
				stroke="var(--w-border-subtle)"
				stroke-width="1"
				stroke-dasharray="3,3"
			/>
			<line
				x1={CX}
				y1={CY - R_CYL - 24}
				x2={CX}
				y2={CY + R_CYL + 24}
				stroke="var(--w-border-subtle)"
				stroke-width="1"
				stroke-dasharray="3,3"
			/>

			<!-- Эталонная окружность калибра (цилиндр 150 мм) -->
			<circle
				cx={CX}
				cy={CY}
				r={R_CYL}
				fill="none"
				stroke="var(--w-text-dim)"
				stroke-width="1.2"
				stroke-dasharray="4,3"
			/>

			<!-- Эпюра радиального давления при установке в цилиндр -->
			{#if inCylinder}
				<polyline
					points={ringModel.pressureRingPts}
					fill="none"
					stroke={ringModel.isUniform ? '#22c55e' : '#ef4444'}
					stroke-width="1.8"
					stroke-dasharray="2,2"
				/>
			{/if}

			<!-- Само поршневое кольцо -->
			<polyline
				points={ringModel.ringPts}
				fill="none"
				stroke="var(--w-accent)"
				stroke-width="4.5"
				stroke-linecap="butt"
				stroke-linejoin="round"
			/>

			<!-- Подписи зон: Спинка (0°) и Замок (180°) -->
			<text
				x={CX - R_CYL - 8}
				y={CY - 8}
				text-anchor="end"
				fill="var(--w-text-main)"
				font-size="8"
				font-weight="700"
			>
				Спинка (0°)
			</text>
			<text
				x={CX - R_CYL - 8}
				y={CY + 12}
				text-anchor="end"
				fill="var(--w-text-muted)"
				font-size="7.4"
			>
				Макс. изгиб
			</text>

			<text
				x={CX + R_CYL + 8}
				y={CY - 8}
				text-anchor="start"
				fill="var(--w-text-main)"
				font-size="8"
				font-weight="700"
			>
				Замок (180°)
			</text>
			<text
				x={CX + R_CYL + 8}
				y={CY + 12}
				text-anchor="start"
				fill="var(--w-text-muted)"
				font-size="7.4"
			>
				Изгиб ≈ 0
			</text>

			<text
				x={CX}
				y="264"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8"
			>
				{inCylinder
					? 'В цилиндре: эпюра давления на стенку (пунктир)'
					: 'Пунктир: калибр Ø150 мм | Янтарь: свободное кольцо'}
			</text>

			<!-- ПРАВАЯ ПАНЕЛЬ: РАЗВЁРТКА ОТ СПИНКИ К ЗАМКУ -->
			<text
				x={PLOT_X + PLOT_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				2. Развёртка от спинки (0°) к замку (180°)
			</text>

			<rect
				x={PLOT_X}
				y={PLOT_Y}
				width={PLOT_W}
				height={PLOT_H}
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			<!-- Линия идеального равномерного прижима -->
			<line
				x1={PLOT_X}
				y1={MID_Y}
				x2={PLOT_X + PLOT_W}
				y2={MID_Y}
				stroke="var(--w-text-dim)"
				stroke-width="1"
				stroke-dasharray="3,3"
			/>
			<text
				x={PLOT_X + 5}
				y={MID_Y - 5}
				fill="var(--w-text-dim)"
				font-size="7.5"
			>
				Норма давления на стенку (100%)
			</text>

			<!-- Вклад 2-й гармоники (овал) -->
			{#if useHarm2}
				<polyline
					points={ringModel.harm2Pts}
					fill="none"
					stroke="#38bdf8"
					stroke-width="1.3"
					stroke-opacity="0.8"
				/>
			{/if}

			<!-- Вклад 3-й гармоники (груша) -->
			{#if useHarm3}
				<polyline
					points={ringModel.harm3Pts}
					fill="none"
					stroke="#ec4899"
					stroke-width="1.3"
					stroke-opacity="0.8"
				/>
			{/if}

			<!-- Итоговое давление по периметру цилиндра -->
			<polyline
				points={ringModel.pressGraphPts}
				fill="none"
				stroke={ringModel.isUniform ? '#22c55e' : '#ef4444'}
				stroke-width="2.4"
				stroke-linejoin="round"
			/>

			<!-- Подписи оси X -->
			<text x={PLOT_X} y={PLOT_Y + PLOT_H + 13} fill="var(--w-text-dim)" font-size="7.8">
				0° (Спинка)
			</text>
			<text x={PLOT_X + PLOT_W / 2} y={PLOT_Y + PLOT_H + 13} text-anchor="middle" fill="var(--w-text-dim)" font-size="7.8">
				90° (Бок)
			</text>
			<text x={PLOT_X + PLOT_W} y={PLOT_Y + PLOT_H + 13} text-anchor="end" fill="var(--w-text-dim)" font-size="7.8">
				180° (Замок)
			</text>

			<text
				x={PLOT_X + PLOT_W / 2}
				y="264"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8"
			>
				Голубой: cos 2φ | Розовый: cos 3φ | {ringModel.isUniform ? 'Зелёный' : 'Красный'}: прижим
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			{#if ringModel.isUniform}
				<b>Идеальный прижим (разброс давления 0%):</b> гармоники <b>cos 2φ</b>, <b>cos 3φ</b> и <b>cos 4φ</b> складываются в ту самую «грушу». При установке в цилиндр 150 мм кольцо превращается в ровный круг и давит на стенки одинаково по всему периметру.
			{:else}
				<b>Перекос прижима (разброс {ringModel.spreadPct}%):</b> без нужных гармоник Фурье кольцо теряет «грушевидность» — в цилиндре возникают провалы (утечка газов) и перегрузки у замка (задиры гильзы). Попробуйте вернуть галочки <b>cos 2φ</b> и <b>cos 3φ</b>!
			{/if}
		</div>
	</div>
</div>
