<script>
	import '#lib/styles/widget.scss';

	let totalN = $state(12); // число частиц (от 4 до 24)
	let isRunning = $state(true);

	const W = 640;
	const H = 290;

	// Границы коробки слева (координаты внутри группы translate(16, 46))
	const BOX_W = 296;
	const BOX_H = 196;
	const R = 6;

	// Вычисление числа сочетаний C(n, k) и log(C(n, k))
	function comb(n, k) {
		if (k < 0 || k > n) return 0;
		if (k === 0 || k === n) return 1;
		let res = 1;
		const m = Math.min(k, n - k);
		for (let i = 1; i <= m; i++) {
			res = (res * (n - i + 1)) / i;
		}
		return Math.round(res);
	}

	function createParticles(count, orderedLeft = false) {
		const list = [];
		for (let i = 0; i < count; i++) {
			const angle = Math.random() * Math.PI * 2;
			const speed = 75 + Math.random() * 65;
			const maxX = orderedLeft ? BOX_W / 2 - R - 4 : BOX_W - R - 4;
			list.push({
				x: R + 4 + Math.random() * Math.max(10, maxX - R - 4),
				y: R + 4 + Math.random() * (BOX_H - 2 * R - 8),
				vx: Math.cos(angle) * speed,
				vy: Math.sin(angle) * speed
			});
		}
		return list;
	}

	let particles = $state(createParticles(12, false));

	let sim = $derived.by(() => {
		const n = particles.length;
		let leftCount = 0;
		for (const p of particles) {
			if (p.x < BOX_W / 2) leftCount++;
		}
		const rightCount = n - leftCount;

		const wCurrent = comb(n, leftCount);
		const wTotal = Math.pow(2, n);
		const sOverK = +Math.log(Math.max(1, wCurrent)).toFixed(2);
		const sMaxOverK = +Math.log(Math.max(1, comb(n, Math.floor(n / 2)))).toFixed(2);

		// Гистограмма всех макросостояний k = 0..n
		const maxComb = comb(n, Math.floor(n / 2));
		const chartW = 256;
		const chartH = 112;
		const stepX = chartW / (n + 1);
		const barW = Math.max(4, stepX - 2.5);

		const bars = [];
		for (let k = 0; k <= n; k++) {
			const c = comb(n, k);
			const h = maxComb > 0 ? Math.max(2, (c / maxComb) * (chartH - 12)) : 2;
			bars.push({
				k,
				x: k * stepX + (stepX - barW) / 2,
				y: chartH - h,
				w: barW,
				h,
				active: k === leftCount
			});
		}

		const isOrdered = leftCount === n || rightCount === n;

		return {
			n,
			leftCount,
			rightCount,
			wCurrent,
			wTotal,
			sOverK,
			sMaxOverK,
			bars,
			isOrdered
		};
	});

	function packLeft() {
		particles = createParticles(totalN, true);
		isRunning = false;
	}

	function releaseChaos() {
		if (sim.isOrdered) {
			// Если все в левом углу, просто запускаем движение — пусть сами разлетаются!
			isRunning = true;
		} else {
			particles = createParticles(totalN, false);
			isRunning = true;
		}
	}

	function handleCountChange() {
		particles = createParticles(totalN, false);
	}

	$effect(() => {
		if (!isRunning) return;

		let rafId;
		let last = performance.now();

		function tick(now) {
			const dt = Math.min(0.04, (now - last) / 1000);
			last = now;

			particles = particles.map((p) => {
				let nx = p.x + p.vx * dt;
				let ny = p.y + p.vy * dt;
				let nvx = p.vx;
				let nvy = p.vy;

				if (nx < R) {
					nx = R;
					nvx = Math.abs(nvx);
				} else if (nx > BOX_W - R) {
					nx = BOX_W - R;
					nvx = -Math.abs(nvx);
				}

				if (ny < R) {
					ny = R;
					nvy = Math.abs(nvy);
				} else if (ny > BOX_H - R) {
					ny = BOX_H - R;
					nvy = -Math.abs(nvy);
				}

				return { x: nx, y: ny, vx: nvx, vy: nvy };
			});

			rafId = requestAnimationFrame(tick);
		}

		rafId = requestAnimationFrame(tick);
		return () => cancelAnimationFrame(rafId);
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button class="z-widget-btn" class:active={sim.isOrdered} onclick={packLeft}>
				🧹 Собрать слева (порядок)
			</button>
			<button class="z-widget-btn play-btn" onclick={releaseChaos}>
				🎲 Запустить хаос
			</button>
			<button class="z-widget-btn" onclick={() => (isRunning = !isRunning)}>
				{isRunning ? '⏸ Пауза' : '▶ Пуск'}
			</button>
		</div>

		<label class="z-widget-group">
			<span class="z-widget-label">Молекул N: {totalN}</span>
			<input
				type="range"
				min="4"
				max="24"
				step="2"
				bind:value={totalN}
				oninput={handleCountChange}
			/>
		</label>
	</div>

	<div class="z-widget-stage">
		<svg viewBox="0 0 {W} {H}" class="z-widget-svg">
			<!-- ==================== ЛЕВАЯ ЧАСТЬ: КОРОБКА БОЛЬЦМАНА ==================== -->
			<g transform="translate(16, 16)">
				<text x="148" y="14" fill="var(--w-text-main)" font-size="11.5" font-weight="700" text-anchor="middle">
					Коробка Больцмана (N = {sim.n})
				</text>

				<!-- Сам сосуд -->
				<g transform="translate(0, 30)">
					<rect
						x="0"
						y="0"
						width={BOX_W}
						height={BOX_H}
						rx="6"
						fill="var(--w-bg-card)"
						stroke={sim.isOrdered ? 'var(--w-accent-cold)' : 'var(--w-border-control)'}
						stroke-width="2"
					/>

					<!-- Воображаемая перегородка посередине -->
					<line
						x1={BOX_W / 2}
						y1="4"
						x2={BOX_W / 2}
						y2={BOX_H - 4}
						stroke="var(--w-text-dim)"
						stroke-width="1.5"
						stroke-dasharray="5 5"
					/>

					<!-- Счётчики половинок в углах сосуда -->
					<text x="12" y="20" fill="var(--w-accent-cold)" font-size="10.5" font-weight="700">
						Слева: {sim.leftCount}
					</text>
					<text x={BOX_W - 12} y="20" fill="var(--w-accent)" font-size="10.5" font-weight="700" text-anchor="end">
						Справа: {sim.rightCount}
					</text>

					<!-- Молекулы -->
					{#each particles as p}
						<circle
							cx={p.x}
							cy={p.y}
							r={R}
							fill={p.x < BOX_W / 2 ? 'var(--w-accent-cold)' : 'var(--w-accent)'}
							stroke="var(--w-bg-stage)"
							stroke-width="1"
						/>
					{/each}
				</g>

				<text x="148" y="248" fill="var(--w-text-dim)" font-size="9.5" text-anchor="middle">
					{sim.isOrdered
						? 'Идеальный порядок: все молекулы в одной половине'
						: 'Молекулы двигаются свободно и сами делятся примерно поровну'}
				</text>
			</g>

			<!-- Разделитель -->
			<line
				x1="330"
				y1="14"
				x2="330"
				y2="274"
				stroke="var(--w-border-control)"
				stroke-width="1"
				stroke-dasharray="4 4"
			/>

			<!-- ==================== ПРАВАЯ ЧАСТЬ: КОМБИНАТОРИКА S = k ln W ==================== -->
			<g transform="translate(346, 16)">
				<text x="138" y="14" fill="var(--w-text-main)" font-size="11.5" font-weight="700" text-anchor="middle">
					Бухгалтерия хаоса: S = k · ln W
				</text>

				<!-- Карточка 1: Число микросостояний W -->
				<rect x="0" y="26" width="134" height="48" rx="6" fill="var(--w-bg-card)" stroke="var(--w-border-control)" />
				<text x="10" y="43" fill="var(--w-text-muted)" font-size="9.5">
					Микросостояний W
				</text>
				<text x="10" y="63" fill="var(--w-accent-cold)" font-size="13" font-weight="700">
					{sim.wCurrent.toLocaleString('ru-RU')}
				</text>

				<!-- Карточка 2: Энтропия S / k -->
				<rect x="142" y="26" width="134" height="48" rx="6" fill="var(--w-bg-card)" stroke="var(--w-border-control)" />
				<text x="152" y="43" fill="var(--w-text-muted)" font-size="9.5">
					Энтропия S / k = ln W
				</text>
				<text x="152" y="63" fill="var(--w-accent)" font-size="13" font-weight="700">
					{sim.sOverK.toFixed(2)} <tspan font-size="9.5" font-weight="400" fill="var(--w-text-muted)">(макс. {sim.sMaxOverK})</tspan>
				</text>

				<!-- Гистограмма распределения W(n_left) -->
				<g transform="translate(10, 92)">
					<rect x="0" y="0" width="256" height="116" rx="4" fill="var(--w-bg-stage)" stroke="var(--w-border-control)" />

					{#each sim.bars as b}
						<rect
							x={b.x}
							y={b.y}
							width={b.w}
							height={b.h}
							rx="1.5"
							fill={b.active ? 'var(--w-accent)' : 'var(--w-accent-cold)'}
							opacity={b.active ? '1' : '0.32'}
						/>
					{/each}

					<text x="8" y="15" fill="var(--w-text-muted)" font-size="8.8">
						Число способов W собрать слева k молекул
					</text>
				</g>

				<!-- Подписи оси X гистограммы -->
				<text x="14" y="222" fill="var(--w-text-dim)" font-size="8.8" text-anchor="start">
					0 (все справа)
				</text>
				<text x="138" y="222" fill="var(--w-accent)" font-size="8.8" font-weight="700" text-anchor="middle">
					{sim.n / 2} : {sim.n / 2} (пик хаоса)
				</text>
				<text x="262" y="222" fill="var(--w-text-dim)" font-size="8.8" text-anchor="end">
					{sim.n} (все слева)
				</text>

				<text x="138" y="244" fill="var(--w-text-dim)" font-size="9.2" text-anchor="middle">
					Всего микросостояний 2^{sim.n} = {sim.wTotal.toLocaleString('ru-RU')}
				</text>
			</g>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if sim.isOrdered}
				Все <b>{sim.n} молекул</b> собраны в одной половине. Такой расклад возможен ровно <b>1 способом</b> (<b>W = 1</b>), поэтому энтропия равна нулю: <b>S = k · ln(1) = 0</b>. Нажмите «Запустить хаос»!
			{:else}
				Сейчас слева <b>{sim.leftCount}</b>, справа <b>{sim.rightCount}</b>. Это макросостояние реализуется <b>{sim.wCurrent.toLocaleString('ru-RU')} способами</b> из {sim.wTotal.toLocaleString('ru-RU')} возможных (<b>S/k = {sim.sOverK.toFixed(2)}</b>). Чем ближе к равенству, тем выше столбик!
			{/if}
		</span>
	</div>
</div>
