<script>
	import '#lib/styles/widget.scss';

	// Скорость частицы в долях от скорости света c
	let beta = $state(0.5);

	const CX = 320;
	const CY = 180;
	const CONE_H = 148;
	const CONE_W = 148; // Угол 45 градусов: dx = c * dt

	// Расчёт мировой линии частицы внутри светового конуса
	let particlePath = $derived.by(() => {
		const dx = beta * CONE_H;
		return {
			x1: CX - dx,
			y1: CY + CONE_H,
			x2: CX + dx,
			y2: CY - CONE_H
		};
	});
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<label class="z-widget-group">
			<span class="z-widget-label">Скорость частицы v = {(beta * 100).toFixed(0)}% c</span>
			<input type="range" min="-0.9" max="0.9" step="0.05" bind:value={beta} />
		</label>

		<div class="z-widget-group">
			<button class="z-widget-btn" onclick={() => (beta = 0)}>Покой (0%)</button>
			<button class="z-widget-btn" onclick={() => (beta = 0.85)}>Разгон (85% c)</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg viewBox="0 0 640 360" class="z-widget-svg">
			<defs>
				<linearGradient id="coneGradFuture" x1="0" y1="1" x2="0" y2="0">
					<stop offset="0%" stop-color="var(--w-accent)" stop-opacity="0.22" />
					<stop offset="100%" stop-color="var(--w-accent)" stop-opacity="0.03" />
				</linearGradient>
				<linearGradient id="coneGradPast" x1="0" y1="0" x2="0" y2="1">
					<stop offset="0%" stop-color="var(--w-accent-cold)" stop-opacity="0.22" />
					<stop offset="100%" stop-color="var(--w-accent-cold)" stop-opacity="0.03" />
				</linearGradient>
			</defs>

			<!-- Сетка координат -->
			<line x1="30" y1={CY} x2="610" y2={CY} stroke="var(--w-border-control)" stroke-width="1" stroke-dasharray="4 4" />
			<line x1={CX} y1="345" x2={CX} y2="15" stroke="var(--w-border-control)" stroke-width="1" />

			<text x="530" y={CY - 8} fill="var(--w-text-dim)" font-size="11">Пространство (x)</text>
			<text x={CX + 8} y="25" fill="var(--w-text-dim)" font-size="11">Время (ct)</text>

			<!-- Заливка конусов будущего и прошлого -->
			<polygon
				points="{CX},{CY} {CX - CONE_W},{CY - CONE_H} {CX + CONE_W},{CY - CONE_H}"
				fill="url(#coneGradFuture)"
			/>
			<polygon
				points="{CX},{CY} {CX - CONE_W},{CY + CONE_H} {CX + CONE_W},{CY + CONE_H}"
				fill="url(#coneGradPast)"
			/>

			<!-- Границы светового конуса (лучи света, 45°) -->
			<line x1={CX - CONE_W} y1={CY + CONE_H} x2={CX + CONE_W} y2={CY - CONE_H} stroke="var(--w-text-muted)" stroke-width="1.5" stroke-dasharray="6 3" />
			<line x1={CX - CONE_W} y1={CY - CONE_H} x2={CX + CONE_W} y2={CY + CONE_H} stroke="var(--w-text-muted)" stroke-width="1.5" stroke-dasharray="6 3" />

			<!-- Подписи областей -->
			<text x={CX} y={CY - 105} fill="var(--w-accent)" font-size="12" font-weight="700" text-anchor="middle">
				АБСОЛЮТНОЕ БУДУЩЕЕ
			</text>
			<text x={CX} y={CY - 90} fill="var(--w-text-muted)" font-size="10" text-anchor="middle">
				(Сюда можно долететь)
			</text>

			<text x={CX} y={CY + 100} fill="var(--w-accent-cold)" font-size="12" font-weight="700" text-anchor="middle">
				АБСОЛЮТНОЕ ПРОШЛОЕ
			</text>
			<text x={CX} y={CY + 115} fill="var(--w-text-muted)" font-size="10" text-anchor="middle">
				(Отсюда пришли причины)
			</text>

			<text x="105" y={CY - 12} fill="var(--w-text-dim)" font-size="11" text-anchor="middle">Абсолютно удалено</text>
			<text x="105" y={CY + 18} fill="var(--w-accent-err)" font-size="10" text-anchor="middle">(Нужно лететь быстрее света)</text>

			<text x="535" y={CY - 12} fill="var(--w-text-dim)" font-size="11" text-anchor="middle">Абсолютно удалено</text>
			<text x="535" y={CY + 18} fill="var(--w-accent-err)" font-size="10" text-anchor="middle">(Запретная зона СТО)</text>

			<!-- Мировая линия электрона -->
			<line
				x1={particlePath.x1}
				y1={particlePath.y1}
				x2={particlePath.x2}
				y2={particlePath.y2}
				stroke="var(--w-accent)"
				stroke-width="3"
			/>

			<!-- Точка «Здесь и сейчас» -->
			<circle cx={CX} cy={CY} r="6" fill="var(--w-accent)" stroke="var(--w-bg-stage)" stroke-width="2" />
			<text x={CX + 12} y={CY + 4} fill="var(--w-text-main)" font-size="11" font-weight="700">
				Событие «Здесь и сейчас»
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			Свет движется строго по пунктирным стенкам конуса (под 45°). Любой материальный объект обречён
			оставаться <b>внутри конуса</b>: чтобы выскочить в боковую серую зону, пришлось бы обогнать свет.
		</span>
	</div>
</div>
