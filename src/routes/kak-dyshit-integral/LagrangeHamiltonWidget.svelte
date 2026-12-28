<script>
	import '#lib/styles/widget.scss';

	const W = 580;
	const H = 264;

	const LEFT_X = 50;
	const LEFT_W = 222;
	const RIGHT_X = 334;
	const RIGHT_W = 222;

	const PLOT_Y = 36;
	const PLOT_H = 176;

	// Фиксированные параметры грузика на пружине для наглядного масштаба: m = 2 кг, k = 4 Н/м
	const MASS = 2;
	const STIFF = 4;

	let formalism = $state('hamilton'); // 'lagrange' | 'hamilton'
	let activeKnob = $state('second'); // 'first' (q) | 'second' (v или p)

	let qVal = $state(1.5); // координата q, м (-2 .. +2)
	let vVal = $state(1.5); // скорость v (для Лагранжа), м/с (-2 .. +2)
	let pVal = $state(3.0); // импульс p (для Гамильтона), кг·м/с (-4 .. +4)

	// Расчёт графиков для левого (сама функция L или H при замороженной второй ручке)
	// и правого (частная производная ∂L/∂... или ∂H/∂...) окон
	const geom = $derived.by(() => {
		const isLag = formalism === 'lagrange';
		const isFirst = activeKnob === 'first'; // крутим q, держим v или p

		// Определяем параметры активной оси X
		let xMin = -2;
		let xMax = 2;
		let curX = qVal;
		let xLabel = 'Координата q (м)';

		if (!isFirst) {
			if (isLag) {
				xMin = -2;
				xMax = 2;
				curX = vVal;
				xLabel = 'Скорость q̇ (м/с)';
			} else {
				xMin = -4;
				xMax = 4;
				curX = pVal;
				xLabel = 'Импульс p (кг·м/с)';
			}
		}

		// Замороженный вклад второй переменной и коэффициент при квадрате активной переменной:
		// f(x) = constTerm + quadCoeff * x²
		// f'(x) = 2 * quadCoeff * x
		let constTerm = 0;
		let quadCoeff = 0;
		let leftTitle = '';
		let rightTitle = '';
		let rightUnit = '';
		let physMeaning = '';

		if (isLag && isFirst) {
			// L(q) при замороженном v: T - k*q²/2 = (m*v²/2) - 2*q²
			constTerm = 0.5 * MASS * vVal * vVal;
			quadCoeff = -0.5 * STIFF;
			leftTitle = 'L(q) при зажатой скорости q̇';
			rightTitle = '∂L / ∂q = −k·q (Сила)';
			rightUnit = 'Сила F (Н)';
			physMeaning = 'Сила пружины F = −k·q';
		} else if (isLag && !isFirst) {
			// L(v) при замороженном q: m*v²/2 - U = 1*v² - (k*q²/2)
			constTerm = -0.5 * STIFF * qVal * qVal;
			quadCoeff = 0.5 * MASS;
			leftTitle = 'L(q̇) при зажатой координате q';
			rightTitle = '∂L / ∂q̇ = m·q̇ (Импульс)';
			rightUnit = 'Импульс p';
			physMeaning = 'Импульс грузика p = m·q̇';
		} else if (!isLag && isFirst) {
			// H(q) при замороженном p: (p²/2m) + k*q²/2 = (p²/4) + 2*q²
			constTerm = (pVal * pVal) / (2 * MASS);
			quadCoeff = 0.5 * STIFF;
			leftTitle = 'H(q) при зажатом импульсе p';
			rightTitle = '∂H / ∂q = +k·q (−ṗ)';
			rightUnit = '∂H/∂q (Н)';
			physMeaning = 'Градиент потенциала k·q = −ṗ';
		} else {
			// H(p) при замороженном q: p²/(2m) + U = 0.25*p² + (k*q²/2)
			constTerm = 0.5 * STIFF * qVal * qVal;
			quadCoeff = 1 / (2 * MASS);
			leftTitle = 'H(p) при зажатой координате q';
			rightTitle = '∂H / ∂p = p / m (Скорость)';
			rightUnit = 'Скорость q̇';
			physMeaning = 'Скорость грузика q̇ = p / m';
		}

		const fVal = constTerm + quadCoeff * curX * curX;
		const dfVal = 2 * quadCoeff * curX;

		// Шкала левого графика: от -10 до +14 Дж
		const yLMin = -10;
		const yLMax = 14;
		const toXL = (x) => LEFT_X + ((x - xMin) / (xMax - xMin)) * LEFT_W;
		const toYL = (y) => PLOT_Y + PLOT_H - ((y - yLMin) / (yLMax - yLMin)) * PLOT_H;

		// Шкала правого графика: от -9 до +9
		const yRMin = -9;
		const yRMax = 9;
		const toXR = (x) => RIGHT_X + ((x - xMin) / (xMax - xMin)) * RIGHT_W;
		const toYR = (y) => PLOT_Y + PLOT_H - ((y - yRMin) / (yRMax - yRMin)) * PLOT_H;

		// Кривая параболы слева
		let paraPts = '';
		const steps = 44;
		for (let i = 0; i <= steps; i += 1) {
			const x = xMin + (i / steps) * (xMax - xMin);
			const y = constTerm + quadCoeff * x * x;
			const clampedY = Math.max(yLMin, Math.min(yLMax, y));
			paraPts += `${toXL(x).toFixed(1)},${toYL(clampedY).toFixed(1)} `;
		}

		// Отрезок касательной в точке curX
		const span = (xMax - xMin) * 0.22;
		const xA = Math.max(xMin, curX - span);
		const xB = Math.min(xMax, curX + span);
		const yA = Math.max(yLMin, Math.min(yLMax, fVal + dfVal * (xA - curX)));
		const yB = Math.max(yLMin, Math.min(yLMax, fVal + dfVal * (xB - curX)));

		// Прямая частной производной справа
		const rxStart = toXR(xMin);
		const ryStart = toYR(Math.max(yRMin, Math.min(yRMax, 2 * quadCoeff * xMin)));
		const rxEnd = toXR(xMax);
		const ryEnd = toYR(Math.max(yRMin, Math.min(yRMax, 2 * quadCoeff * xMax)));

		// Сетки осей
		const yTicksL = Array(-8, -4, 0, 4, 8, 12);
		const yGridL = Array();
		for (let i = 0; i < yTicksL.length; i += 1) {
			yGridL.push({ val: yTicksL[i], y: toYL(yTicksL[i]) });
		}

		const yTicksR = Array(-8, -4, 0, 4, 8);
		const yGridR = Array();
		for (let i = 0; i < yTicksR.length; i += 1) {
			yGridR.push({ val: yTicksR[i], y: toYR(yTicksR[i]) });
		}

		const xGridL = Array();
		const xGridR = Array();
		const xSteps = 4;
		for (let i = 0; i <= xSteps; i += 1) {
			const xv = xMin + (i / xSteps) * (xMax - xMin);
			xGridL.push({ val: xv.toFixed(0), x: toXL(xv) });
			xGridR.push({ val: xv.toFixed(0), x: toXR(xv) });
		}

		return {
			isLag,
			isFirst,
			curX,
			xLabel,
			leftTitle,
			rightTitle,
			rightUnit,
			physMeaning,
			fVal,
			dfVal,
			paraPts: paraPts.trim(),
			cxL: toXL(curX),
			cyL: toYL(Math.max(yLMin, Math.min(yLMax, fVal))),
			tanX1: toXL(xA),
			tanY1: toYL(yA),
			tanX2: toXL(xB),
			tanY2: toYL(yB),
			rxStart,
			ryStart,
			rxEnd,
			ryEnd,
			cxR: toXR(curX),
			cyR: toYR(Math.max(yRMin, Math.min(yRMax, dfVal))),
			zeroYL: toYL(0),
			zeroYR: toYR(0),
			zeroXL: toXL(0),
			zeroXR: toXR(0),
			yGridL,
			xGridL,
			yGridR,
			xGridR
		};
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				class:active={formalism === 'lagrange'}
				onclick={() => (formalism = 'lagrange')}
			>
				Лагранжиан L = T − U
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={formalism === 'hamilton'}
				onclick={() => (formalism = 'hamilton')}
			>
				Гамильтониан H = T + U
			</button>
		</div>

		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				class:active={activeKnob === 'first'}
				onclick={() => (activeKnob = 'first')}
			>
				Крутить q (держать {formalism === 'lagrange' ? 'q̇' : 'p'})
			</button>
			<button
				type="button"
				class="z-widget-btn"
				class:active={activeKnob === 'second'}
				onclick={() => (activeKnob = 'second')}
			>
				Крутить {formalism === 'lagrange' ? 'q̇' : 'p'} (держать q)
			</button>
		</div>
	</div>

	<div class="z-widget-toolbar" style="margin-top: -0.35rem;">
		<div class="z-widget-group">
			<span class="z-widget-label">
				Координата q: <b>{qVal.toFixed(1)} м</b> {activeKnob === 'second' ? '(зажата)' : ''}
			</span>
			<input type="range" min="-2" max="2" step="0.2" bind:value={qVal} />
		</div>

		{#if formalism === 'lagrange'}
			<div class="z-widget-group">
				<span class="z-widget-label">
					Скорость q̇: <b>{vVal.toFixed(1)} м/с</b> {activeKnob === 'first' ? '(зажата)' : ''}
				</span>
				<input type="range" min="-2" max="2" step="0.2" bind:value={vVal} />
			</div>
		{:else}
			<div class="z-widget-group">
				<span class="z-widget-label">
					Импульс p: <b>{pVal.toFixed(1)} кг·м/с</b> {activeKnob === 'first' ? '(зажат)' : ''}
				</span>
				<input type="range" min="-4" max="4" step="0.4" bind:value={pVal} />
			</div>
		{/if}
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Сравнение частных производных лагранжиана и гамильтониана по координате, скорости и импульсу"
		>
			<!-- ЛЕВЫЙ ГРАФИК: ПАРАБОЛА L ИЛИ H ПО ВЫБРАННОЙ ПЕРЕМЕННОЙ -->
			<text
				x={LEFT_X + LEFT_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.3"
				font-weight="700"
			>
				1. {geom.leftTitle}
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

			{#each geom.yGridL as yg}
				<line
					x1={LEFT_X}
					y1={yg.y}
					x2={LEFT_X + LEFT_W}
					y2={yg.y}
					stroke={yg.val === 0 ? 'var(--w-text-muted)' : 'var(--w-border-subtle)'}
					stroke-width={yg.val === 0 ? '1.2' : '1'}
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

			{#each geom.xGridL as xg}
				<line
					x1={xg.x}
					y1={PLOT_Y}
					x2={xg.x}
					y2={PLOT_Y + PLOT_H}
					stroke={xg.val === '0' ? 'var(--w-text-muted)' : 'var(--w-border-subtle)'}
					stroke-width={xg.val === '0' ? '1.2' : '1'}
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
				x={LEFT_X - 28}
				y={PLOT_Y + PLOT_H / 2}
				text-anchor="middle"
				fill="var(--w-accent)"
				font-size="8"
				transform="rotate(-90, {LEFT_X - 28}, {PLOT_Y + PLOT_H / 2})"
			>
				{geom.isLag ? 'Лагранжиан L (Дж)' : 'Гамильтониан H (Дж)'}
			</text>

			<!-- Парабола L или H -->
			<polyline
				points={geom.paraPts}
				fill="none"
				stroke="var(--w-accent)"
				stroke-width="2.5"
			/>

			<!-- Касательная в текущей точке (наклон = частная производная) -->
			<line
				x1={geom.tanX1}
				y1={geom.tanY1}
				x2={geom.tanX2}
				y2={geom.tanY2}
				stroke="#22c55e"
				stroke-width="1.7"
				stroke-dasharray="4,2"
			/>

			<circle
				cx={geom.cxL}
				cy={geom.cyL}
				r="4.2"
				fill="var(--w-accent)"
				stroke="var(--w-bg-stage)"
				stroke-width="1.3"
			/>

			<text
				x={LEFT_X + LEFT_W / 2}
				y="246"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
			>
				{geom.xLabel} · Значение: {geom.fVal.toFixed(2)} Дж
			</text>

			<!-- ПРАВЫЙ ГРАФИК: ЧАСТНАЯ ПРОИЗВОДНАЯ (ПРЯМАЯ ЛИНИЯ) -->
			<text
				x={RIGHT_X + RIGHT_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.3"
				font-weight="700"
			>
				2. {geom.rightTitle}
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

			{#each geom.yGridR as yg}
				<line
					x1={RIGHT_X}
					y1={yg.y}
					x2={RIGHT_X + RIGHT_W}
					y2={yg.y}
					stroke={yg.val === 0 ? 'var(--w-text-muted)' : 'var(--w-border-subtle)'}
					stroke-width={yg.val === 0 ? '1.2' : '1'}
				/>
				<text
					x={RIGHT_X - 5}
					y={yg.y + 3}
					text-anchor="end"
					fill="var(--w-text-dim)"
					font-size="7.8"
				>
					{yg.val}
				</text>
			{/each}

			{#each geom.xGridR as xg}
				<line
					x1={xg.x}
					y1={PLOT_Y}
					x2={xg.x}
					y2={PLOT_Y + PLOT_H}
					stroke={xg.val === '0' ? 'var(--w-text-muted)' : 'var(--w-border-subtle)'}
					stroke-width={xg.val === '0' ? '1.2' : '1'}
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
				x={RIGHT_X - 28}
				y={PLOT_Y + PLOT_H / 2}
				text-anchor="middle"
				fill="#38bdf8"
				font-size="8"
				transform="rotate(-90, {RIGHT_X - 28}, {PLOT_Y + PLOT_H / 2})"
			>
				{geom.rightUnit}
			</text>

			<!-- Прямая линия частной производной -->
			<line
				x1={geom.rxStart}
				y1={geom.ryStart}
				x2={geom.rxEnd}
				y2={geom.ryEnd}
				stroke="#38bdf8"
				stroke-width="2.5"
			/>

			<circle
				cx={geom.cxR}
				cy={geom.cyR}
				r="4.2"
				fill="#22c55e"
				stroke="var(--w-bg-stage)"
				stroke-width="1.3"
			/>

			<text
				x={RIGHT_X + RIGHT_W / 2}
				y="246"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
			>
				Наклон касательной = {geom.dfVal.toFixed(2)} ({geom.physMeaning})
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>Станок частных производных:</b> зажатая ручка сдвигает всю параболу вверх или вниз, <b>не меняя её кривизны</b>. Поэтому зелёная касательная слева и прямая частной производной справа зависят только от той ручки, которую мы крутим сейчас!
		</div>
	</div>
</div>
