<script>
	import '#lib/styles/widget.scss';

	// Нормированная координата датчика в тоннеле: -1 (левый край) .. 0 (центр) .. +1 (правый край)
	let pos = $state(-0.45);

	const R_EARTH_KM = 6371;
	const T_SURFACE = 20; // °C
	const T_CORE = 5500; // °C

	// Гладкая «шляпа» (колоколообразный профиль температуры)
	function tempProfile(u) {
		// u ∈ [-1, 1], в центре (u = 0) максимум = 1, на краях (|u| = 1) ≈ 0
		const bell = Math.exp(-3.2 * u * u);
		const edgeTaper = Math.max(0, 1 - Math.pow(Math.abs(u), 6));
		return bell * edgeTaper;
	}

	let telemetry = $derived.by(() => {
		const normT = tempProfile(pos);
		const tempC = Math.round(T_SURFACE + (T_CORE - T_SURFACE) * normT);
		const distFromCenterKm = Math.round(Math.abs(pos) * R_EARTH_KM);
		const depthKm = R_EARTH_KM - distFromCenterKm;

		// Координаты на SVG (диаметр планеты от x = -110 до x = +110)
		const svgX = pos * 110;
		const tunnelY = -48;

		// Ось графика: yBase = 118 (минимум), yPeak = 54 (максимум)
		const yBase = 118;
		const yPeak = 54;
		const curveY = yBase - normT * (yBase - yPeak);

		return {
			normT,
			tempC,
			depthKm,
			svgX,
			tunnelY,
			yBase,
			yPeak,
			curveY
		};
	});

	// Предварительно рассчитанные точки кривой температуры для SVG
	const curvePaths = (() => {
		const steps = 80;
		const yBase = 118;
		const yPeak = 54;
		let lineD = '';
		for (let i = 0; i <= steps; i++) {
			const u = -1 + (2 * i) / steps;
			const x = u * 110;
			const y = yBase - tempProfile(u) * (yBase - yPeak);
			lineD += i === 0 ? `M ${x.toFixed(1)} ${y.toFixed(1)}` : ` L ${x.toFixed(1)} ${y.toFixed(1)}`;
		}
		const areaD = `${lineD} L 110 ${yBase} L -110 ${yBase} Z`;
		return { lineD, areaD };
	})();

	function setPreset(val) {
		pos = val;
	}

	function resetWidget() {
		pos = 0;
	}
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group" style="flex: 1; min-width: 210px;">
			<span class="z-widget-label">Зонд в тоннеле:</span>
			<input
				class="z-widget-slider"
				type="range"
				min="-1"
				max="1"
				step="0.01"
				bind:value={pos}
				aria-label="Положение термометра в тоннеле"
			/>
		</div>

		<div class="z-widget-group">
			<button class="z-widget-btn" class:active={pos <= -0.98} onclick={() => setPreset(-1)}>
				Край (−R)
			</button>
			<button class="z-widget-btn" class:active={Math.abs(pos) < 0.02} onclick={() => setPreset(0)}>
				Центр (0)
			</button>
			<button class="z-widget-btn" class:active={pos >= 0.98} onclick={() => setPreset(1)}>
				Край (+R)
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="-210 -145 420 290"
			ondblclick={resetWidget}
			role="img"
			aria-label="Одномерный тоннель сквозь Землю и развёрнутый под ним двухмерный график температуры"
		>
			<defs>
				<!-- Температурный градиент недр Земли -->
				<radialGradient id="earthCoreHeat" cx="50%" cy="50%" r="50%">
					<stop offset="0%" stop-color="#fef08a" />
					<stop offset="22%" stop-color="#f97316" />
					<stop offset="58%" stop-color="#dc2626" />
					<stop offset="88%" stop-color="#7f1d1d" />
					<stop offset="100%" stop-color="#1e293b" />
				</radialGradient>

				<!-- Заливка под 2D-графиком -->
				<linearGradient id="graphHeatFill" x1="0%" y1="0%" x2="0%" y2="100%">
					<stop offset="0%" stop-color="#ef4444" stop-opacity="0.45" />
					<stop offset="100%" stop-color="#ef4444" stop-opacity="0.04" />
				</linearGradient>
			</defs>

			<!-- Подпись верхнего слоя (1D) -->
			<text x="-195" y="-122" fill="var(--w-text-muted)" font-size="10" font-weight="600">
				1D · Тоннель по диаметру
			</text>

			<!-- Шар планеты -->
			<circle
				cx="0"
				cy={telemetry.tunnelY}
				r="86"
				fill="url(#earthCoreHeat)"
				stroke="#38bdf8"
				stroke-width="2"
			/>

			<!-- Тоннель сквозь планету -->
			<rect
				x="-110"
				y={telemetry.tunnelY - 5}
				width="220"
				height="10"
				rx="3"
				fill="#0b0f19"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			<!-- Метки краёв тоннеля (−R и +R) -->
			<text x="-116" y={telemetry.tunnelY + 3} text-anchor="end" fill="var(--w-text-muted)" font-family="var(--w-font-mono)" font-size="9.5">
				−R
			</text>
			<text x="116" y={telemetry.tunnelY + 3} text-anchor="start" fill="var(--w-text-muted)" font-family="var(--w-font-mono)" font-size="9.5">
				+R
			</text>

			<!-- Кабель от левого края до термометра -->
			<line
				x1="-110"
				y1={telemetry.tunnelY}
				x2={telemetry.svgX}
				y2={telemetry.tunnelY}
				stroke="var(--w-accent)"
				stroke-width="1.8"
			/>

			<!-- Разделитель между 1D-миром и 2D-графиком -->
			<line
				x1="-195"
				y1="44"
				x2="195"
				y2="44"
				stroke="var(--w-border-subtle)"
				stroke-dasharray="4 4"
			/>
			<text x="-195" y="58" fill="var(--w-text-muted)" font-size="10" font-weight="600">
				2D · Развёрнутый график T(x)
			</text>

			<!-- Оси 2D-графика -->
			<line
				x1="-125"
				y1={telemetry.yBase}
				x2="132"
				y2={telemetry.yBase}
				stroke="var(--w-text-dim)"
				stroke-width="1.2"
			/>
			<polygon points="136,118 130,115 130,121" fill="var(--w-text-dim)" />
			<text x="140" y="121" fill="var(--w-text-muted)" font-family="var(--w-font-mono)" font-size="10">
				x
			</text>

			<!-- Вертикальная ось температуры T в центре -->
			<line
				x1="0"
				y1={telemetry.yBase + 6}
				x2="0"
				y2="48"
				stroke="var(--w-border-control)"
				stroke-width="1"
				stroke-dasharray="2 3"
			/>
			<text x="5" y="54" fill="var(--w-text-muted)" font-family="var(--w-font-mono)" font-size="10">
				T(x)
			</text>

			<!-- Заливка и линия температурной «шляпы» -->
			<path d={curvePaths.areaD} fill="url(#graphHeatFill)" />
			<path
				d={curvePaths.lineD}
				fill="none"
				stroke="#ef4444"
				stroke-width="2.2"
				stroke-linecap="round"
			/>

			<!-- Сквозная вертикальная линия-визир (связывает 1D-зонд и 2D-точку) -->
			<line
				x1={telemetry.svgX}
				y1={telemetry.tunnelY}
				x2={telemetry.svgX}
				y2={telemetry.yBase}
				stroke="var(--w-accent)"
				stroke-width="1.2"
				stroke-dasharray="3 3"
			/>

			<!-- Термометр (кружок) в тоннеле -->
			<circle
				cx={telemetry.svgX}
				cy={telemetry.tunnelY}
				r="5.5"
				fill="var(--w-accent)"
				stroke="#0f172a"
				stroke-width="1.5"
			/>

			<!-- Соответствующая точка на 2D-графике -->
			<circle
				cx={telemetry.svgX}
				cy={telemetry.curveY}
				r="4.5"
				fill="#ef4444"
				stroke="#fef2f2"
				stroke-width="1.5"
			/>

			<!-- Выноска с температурой над точкой графика -->
			<text
				x={telemetry.svgX}
				y={telemetry.curveY - 9}
				text-anchor="middle"
				fill="var(--w-accent)"
				font-family="var(--w-font-mono)"
				font-size="10.5"
				font-weight="700"
			>
				{telemetry.tempC} °C
			</text>

			<text x="195" y="137" text-anchor="end" fill="var(--w-text-dim)" font-size="9.5">
				Двигайте ползунок · двойной щелчок ставит зонд в центр
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			Глубина: <b>{telemetry.depthKm} км</b> · Температура: <b style="color: #ef4444;">{telemetry.tempC} °C</b> — одномерное перемещение вдоль тоннеля разворачивается в дополнительное измерение на графике.
		</span>
	</div>
</div>
