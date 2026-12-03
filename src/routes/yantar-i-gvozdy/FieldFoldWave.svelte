<script>
	import { onDestroy } from 'svelte';
	import '#lib/styles/widget.scss';

	let phase = $state(0); // Фаза волны (в радианах)
	let isPlaying = $state(false);
	let animId = null;

	const NODE_COUNT = 13; // Количество «микросфер» в 1D-цепочке (от -π до +π с шагом π/6)
	const X_MIN = -180;
	const X_MAX = 180;
	const WAVE_Y_ZERO = -42; // Ось X синусоиды
	const WAVE_AMP = 46; // Амплитуда синусоиды
	const CHAIN_Y = 64; // Уровень 1D-цепочки шариков

	// Вычисление узлов (кружочков) в нижней части и соответствующих точек на синусоиде
	let nodes = $derived.by(() => {
		const list = [];
		for (let i = 0; i < NODE_COUNT; i++) {
			const u = i / (NODE_COUNT - 1); // 0 .. 1
			const x = X_MIN + (X_MAX - X_MIN) * u;
			// Полная волна от -π до +π
			const angle = -Math.PI + 2 * Math.PI * u - phase;
			const val = Math.sin(angle);
			const waveY = WAVE_Y_ZERO - val * WAVE_AMP;

			// Форматируем число для записи прямо на шарике
			const rounded = Math.abs(val) < 0.04 ? 0 : val;
			const label = rounded > 0 ? `+${rounded.toFixed(1)}` : rounded.toFixed(1);

			list.push({
				id: i,
				x,
				val: rounded,
				label,
				waveY
			});
		}
		return list;
	});

	// Плавная кривая синусоиды в верхней части
	let wavePath = $derived.by(() => {
		const steps = 96;
		let d = '';
		for (let i = 0; i <= steps; i++) {
			const u = i / steps;
			const x = X_MIN + (X_MAX - X_MIN) * u;
			const angle = -Math.PI + 2 * Math.PI * u - phase;
			const y = WAVE_Y_ZERO - Math.sin(angle) * WAVE_AMP;
			d += i === 0 ? `M ${x.toFixed(1)} ${y.toFixed(1)}` : ` L ${x.toFixed(1)} ${y.toFixed(1)}`;
		}
		return d;
	});

	function stopAnim() {
		if (animId) cancelAnimationFrame(animId);
		animId = null;
		isPlaying = false;
	}

	function togglePlay() {
		if (isPlaying) {
			stopAnim();
			return;
		}
		isPlaying = true;
		let last = performance.now();

		function loop(now) {
			if (!isPlaying) return;
			const dt = Math.min((now - last) / 1000, 0.05);
			last = now;
			phase = (phase + dt * 2.1) % (2 * Math.PI);
			animId = requestAnimationFrame(loop);
		}

		animId = requestAnimationFrame(loop);
	}

	function stepWave() {
		stopAnim();
		phase = (phase + Math.PI / 6) % (2 * Math.PI);
	}

	function resetWidget() {
		stopAnim();
		phase = 0;
	}

	onDestroy(() => {
		stopAnim();
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				class="z-widget-btn"
				class:active={isPlaying}
				onclick={togglePlay}
			>
				{isPlaying ? '❚❚ Пауза' : '▶ Пуск'}
			</button>
			<button class="z-widget-btn" onclick={stepWave}>
				Шаг +30°
			</button>
			<button class="z-widget-btn" onclick={resetWidget}>
				Сброс
			</button>
		</div>

		<div class="z-widget-group" style="font-family: var(--w-font-mono); font-size: 0.78rem;">
			<span style="color: var(--w-accent);">● +1.0 исток</span>
			<span style="color: var(--w-text-dim);">/</span>
			<span style="color: var(--w-accent-cold);">● −1.0 сток</span>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="-215 -115 430 225"
			ondblclick={resetWidget}
			role="img"
			aria-label="Сворачивание двухмерной синусоиды в одномерный ряд микросфер с числовыми значениями поля"
		>
			<!-- Заголовок верхнего слоя (2D) -->
			<text x="-195" y="-96" fill="var(--w-text-muted)" font-size="10" font-weight="600">
				2D · График интенсивности поля E(x, t)
			</text>

			<!-- Нулевая линия синусоиды -->
			<line
				x1={X_MIN - 10}
				y1={WAVE_Y_ZERO}
				x2={X_MAX + 12}
				y2={WAVE_Y_ZERO}
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			<!-- Вертикальные проекции от синусоиды к каждому шарику -->
			{#each nodes as node (node.id)}
				{@const strokeColor =
					node.val > 0
						? 'var(--w-accent)'
						: node.val < 0
							? 'var(--w-accent-cold)'
							: 'var(--w-border-control)'}
				<line
					x1={node.x}
					y1={node.waveY}
					x2={node.x}
					y2={CHAIN_Y - 14}
					stroke={strokeColor}
					stroke-width="1"
					stroke-dasharray="2.5 2.5"
					opacity="0.55"
				/>
			{/each}

			<!-- Сама синусоида -->
			<path
				d={wavePath}
				fill="none"
				stroke="var(--w-text)"
				stroke-width="2"
				stroke-linecap="round"
			/>

			<!-- Точки на синусоиде -->
			{#each nodes as node (node.id)}
				{@const dotColor =
					node.val > 0
						? 'var(--w-accent)'
						: node.val < 0
							? 'var(--w-accent-cold)'
							: 'var(--w-text-muted)'}
				<circle
					cx={node.x}
					cy={node.waveY}
					r="3.2"
					fill={dotColor}
				/>
			{/each}

			<!-- Разделитель между 2D-графиком и 1D-линией поля -->
			<line
				x1="-195"
				y1="18"
				x2="195"
				y2="18"
				stroke="var(--w-border-subtle)"
				stroke-dasharray="4 4"
			/>
			<text x="-195" y="34" fill="var(--w-text-muted)" font-size="10" font-weight="600">
				1D · Поле, свёрнутое в цепочку чисел на микросферах
			</text>

			<!-- Тонкая соединительная ось 1D-цепочки -->
			<line
				x1={X_MIN}
				y1={CHAIN_Y}
				x2={X_MAX}
				y2={CHAIN_Y}
				stroke="var(--w-border)"
				stroke-width="1.2"
			/>

			<!-- Кружочки (микросферы) со значениями внутри -->
			{#each nodes as node (node.id)}
				{@const isPos = node.val > 0}
				{@const isNeg = node.val < 0}
				{@const intensity = Math.abs(node.val)}
				{@const fillCol = isPos
					? `rgba(245, 158, 11, ${(0.12 + 0.35 * intensity).toFixed(2)})`
					: isNeg
						? `rgba(56, 189, 248, ${(0.12 + 0.35 * intensity).toFixed(2)})`
						: 'rgba(255, 255, 255, 0.04)'}
				{@const strokeCol = isPos
					? 'var(--w-accent)'
					: isNeg
						? 'var(--w-accent-cold)'
						: 'var(--w-border-control)'}
				<g transform={`translate(${node.x}, ${CHAIN_Y})`}>
					<circle
						r="12.5"
						fill={fillCol}
						stroke={strokeCol}
						stroke-width={intensity > 0.7 ? '1.6' : '1.1'}
					/>
					<text
						x="0"
						y="3.2"
						text-anchor="middle"
						fill="var(--w-text)"
						font-family="var(--w-font-mono)"
						font-size="8.2"
						font-weight="700"
					>
						{node.label}
					</text>
				</g>
			{/each}

			<text x="195" y="102" text-anchor="end" fill="var(--w-text-dim)" font-size="9.5">
				Нажмите «Пуск», чтобы увидеть колебания значений · двойной щелчок сбрасывает фазу
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			Дополнительное измерение графика больше не нужно: вся информация о волне уместилась в <b>одномерном ряду чисел</b>, приписанных точкам пространства.
		</span>
	</div>
</div>
