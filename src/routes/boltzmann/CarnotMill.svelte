<script>
	import '#lib/styles/widget.scss';

	// Температура нагревателя фиксирована (600 K ≈ 327 °C), холодильник меняется от 60 K до 600 K
	const T1 = 600;
	let t2 = $state(300); // по умолчанию 300 K (комнатная ~27 °C), КПД = 50%
	let isRunning = $state(true);
	let angle = $state(0);

	const W = 640;
	const H = 290;

	let sim = $derived.by(() => {
		const eta = Math.max(0, (T1 - t2) / T1); // КПД Карно от 0 до 0.90
		const etaPct = Math.round(eta * 100);
		const stalled = eta <= 0.005;

		// Левая панель: водяная мельница (h1 = 10 м, h2 от 1 м до 10 м)
		const h1 = 10;
		const h2 = +(h1 * (1 - eta)).toFixed(1);

		// Верхний бьеф плотины на y = 74, дно русла на y = 240 (диапазон 166 px).
		// При eta = 0 (h2 = 10 м) нижняя вода поднимается ровно до y = 74 (вровень с плотиной!).
		const lowerWaterY = 74 + eta * 166;
		const lowerWaterH = 240 - lowerWaterY;

		// Вращение водяного колеса против часовой стрелки
		const wheelAngle = (360 - angle) % 360;

		// Правая панель: толщины стрелок теплового потока (Q1 = A + Q2)
		const q1Width = 22;
		const workWidth = Math.max(0, q1Width * eta);
		const q2Width = Math.max(0, q1Width * (1 - eta));

		return {
			eta,
			etaPct,
			stalled,
			h1,
			h2,
			lowerWaterY,
			lowerWaterH,
			wheelAngle,
			q1Width,
			workWidth,
			q2Width,
			t1C: T1 - 273,
			t2C: t2 - 273
		};
	});

	$effect(() => {
		if (!isRunning || sim.stalled) return;

		let rafId;
		let last = performance.now();

		function tick(now) {
			const dt = (now - last) / 1000;
			last = now;
			// Скорость вращения пропорциональна КПД (перепаду высот/температур)
			angle = (angle + dt * 160 * sim.eta) % 360;
			rafId = requestAnimationFrame(tick);
		}

		rafId = requestAnimationFrame(tick);
		return () => cancelAnimationFrame(rafId);
	});

	function setPreset(targetT2) {
		t2 = targetT2;
		if (targetT2 < T1) isRunning = true;
	}
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<label class="z-widget-group">
			<span class="z-widget-label">Холодильник T₂: {t2} K ({sim.t2C > 0 ? `+${sim.t2C}` : sim.t2C} °C)</span>
			<input type="range" min="60" max="600" step="10" bind:value={t2} />
		</label>

		<div class="z-widget-group">
			<button class="z-widget-btn" class:active={t2 === 300} onclick={() => setPreset(300)}>
				Обычный (300 K)
			</button>
			<button class="z-widget-btn" class:active={t2 === 60} onclick={() => setPreset(60)}>
				Криоген (60 K)
			</button>
			<button class="z-widget-btn" class:active={t2 === 600} onclick={() => setPreset(600)}>
				Без перепада (600 K)
			</button>
		</div>

		<button class="z-widget-btn play-btn" onclick={() => (isRunning = !isRunning)} disabled={sim.stalled}>
			{isRunning && !sim.stalled ? '⏸ Пауза' : '▶ Пуск'}
		</button>
	</div>

	<div class="z-widget-stage">
		<svg viewBox="0 0 {W} {H}" class="z-widget-svg">
			<!-- Разделитель двух моделей -->
			<line
				x1="316"
				y1="14"
				x2="316"
				y2="274"
				stroke="var(--w-border-control)"
				stroke-width="1"
				stroke-dasharray="4 4"
			/>

			<!-- ==================== ЛЕВАЯ ЧАСТЬ: ВОДЯНАЯ МЕЛЬНИЦА ==================== -->
			<g transform="translate(14, 14)">
				<text x="144" y="14" fill="var(--w-text-main)" font-size="11.5" font-weight="700" text-anchor="middle">
					1. Водяное колесо (аналогия Карно)
				</text>
				<text x="144" y="30" fill="var(--w-text-muted)" font-size="10" text-anchor="middle">
					Перепад высот: Δh = {(sim.h1 - sim.h2).toFixed(1)} м (h₁ = {sim.h1} м → h₂ = {sim.h2} м)
				</text>

				<!-- Верхний бьеф плотины (y = 74) -->
				<rect x="6" y="74" width="94" height="22" rx="2" fill="var(--w-accent-cold)" opacity="0.28" />
				<line x1="6" y1="74" x2="100" y2="74" stroke="var(--w-accent-cold)" stroke-width="2" />
				<text x="53" y="66" fill="var(--w-accent-cold)" font-size="9.5" font-weight="700" text-anchor="middle">
					Плотина h₁
				</text>

				<!-- Тело плотины (от y = 96 до дна y = 240) -->
				<rect x="6" y="96" width="96" height="144" fill="var(--w-bg-btn)" stroke="var(--w-border-control)" />

				<!-- Нижнее русло (при eta = 0 поднимается до y = 74, вровень с плотиной h1) -->
				<rect
					x="102"
					y={sim.lowerWaterY}
					width="186"
					height={sim.lowerWaterH}
					fill="var(--w-accent-cold)"
					opacity="0.24"
				/>
				<line
					x1="102"
					y1={sim.lowerWaterY}
					x2="288"
					y2={sim.lowerWaterY}
					stroke="var(--w-accent-cold)"
					stroke-width="1.8"
				/>
				<text
					x="246"
					y={sim.stalled ? 66 : Math.max(66, sim.lowerWaterY - 6)}
					fill="var(--w-accent-cold)"
					font-size="9.5"
					font-weight={sim.stalled ? '700' : '400'}
					text-anchor="middle"
				>
					{sim.stalled ? 'Русло h₂ = h₁' : 'Русло h₂'}
				</text>

				<!-- Лоток на уровне y = 78 -->
				<rect x="96" y="78" width="24" height="7" fill="var(--w-accent-cold)" opacity="0.65" />

				<!-- Водяное колесо (ось поднята к лотку на y = 114, крутится ПРОТИВ часовой стрелки) -->
				<g transform="translate(162, 114)">
					<circle r="44" fill="var(--w-bg-card)" stroke="var(--w-text-muted)" stroke-width="2" />
					<circle r="28" fill="none" stroke="var(--w-border-control)" stroke-width="1.5" />

					<!-- Вращающиеся лопасти против часовой стрелки -->
					<g transform="rotate({sim.wheelAngle})">
						<line x1="-44" y1="0" x2="44" y2="0" stroke="var(--w-text-main)" stroke-width="2" />
						<line x1="0" y1="-44" x2="0" y2="44" stroke="var(--w-text-main)" stroke-width="2" />
						<line x1="-31" y1="-31" x2="31" y2="31" stroke="var(--w-text-muted)" stroke-width="1.5" />
						<line x1="-31" y1="31" x2="31" y2="-31" stroke="var(--w-text-muted)" stroke-width="1.5" />
					</g>

					<circle r="7" fill="var(--w-accent-cold)" />
				</g>

				<!-- Падающая струя воды из лотка на левую сторону колеса (вниз-влево/по касательной) -->
				{#if !sim.stalled}
					<path
						d="M 118,81 Q 124,96 122,126"
						fill="none"
						stroke="var(--w-accent-cold)"
						stroke-width={3 + sim.eta * 6}
						stroke-linecap="round"
						opacity="0.8"
					/>
				{/if}

				<!-- Стрелка уровня перепада высот справа -->
				{#if !sim.stalled && sim.lowerWaterY > 86}
					<line x1="278" y1="74" x2="278" y2={sim.lowerWaterY} stroke="var(--w-text-dim)" stroke-dasharray="3 3" />
					<text x="274" y={(74 + sim.lowerWaterY) / 2 + 3} fill="var(--w-text-muted)" font-size="9" text-anchor="end">
						Δh
					</text>
				{/if}

				<text x="144" y="256" fill="var(--w-text-dim)" font-size="9.5" text-anchor="middle">
					{sim.stalled ? 'Уровни сравнялись (h₁ = h₂) — колесо затоплено и стоит' : 'Вода бьёт в левый край и крутит колесо против часовой'}
				</text>
			</g>

			<!-- ==================== ПРАВАЯ ЧАСТЬ: ТЕПЛОВАЯ МАШИНА КАРНО ==================== -->
			<g transform="translate(330, 14)">
				<text x="148" y="14" fill="var(--w-text-main)" font-size="11.5" font-weight="700" text-anchor="middle">
					2. Идеальная машина Карно
				</text>
				<text x="148" y="30" fill="var(--w-text-muted)" font-size="10" text-anchor="middle">
					Макс. КПД: η = 1 − T₂/T₁ = <tspan fill="var(--w-accent)" font-weight="700">{sim.etaPct}%</tspan>
				</text>

				<!-- Нагреватель T1 (верхний блок) -->
				<rect
					x="34"
					y="44"
					width="140"
					height="34"
					rx="6"
					fill="var(--w-accent-err)"
					opacity="0.22"
					stroke="var(--w-accent-err)"
					stroke-width="1.5"
				/>
				<text x="104" y="65" fill="var(--w-text-main)" font-size="10.5" font-weight="700" text-anchor="middle">
					Нагреватель T₁ = {T1} K
				</text>

				<!-- Поток тепла Q1 сверху в рабочее тело -->
				{#if !sim.stalled}
					<line
						x1="104"
						y1="78"
						x2="104"
						y2="112"
						stroke="var(--w-accent-err)"
						stroke-width={sim.q1Width}
						opacity="0.45"
					/>
					<text x="86" y="99" fill="var(--w-accent-err)" font-size="9.5" font-weight="700" text-anchor="end">
						Q₁ (100%)
					</text>
				{/if}

				<!-- Рабочее тело (цилиндр/турбина по центру) -->
				<rect
					x="54"
					y="112"
					width="100"
					height="46"
					rx="8"
					fill="var(--w-bg-card)"
					stroke={sim.stalled ? 'var(--w-border-control)' : 'var(--w-accent)'}
					stroke-width="2"
				/>
				<text x="104" y="133" fill="var(--w-text-main)" font-size="10" font-weight="700" text-anchor="middle">
					Цикл Карно
				</text>
				<text x="104" y="147" fill="var(--w-text-muted)" font-size="9" text-anchor="middle">
					{sim.stalled ? 'Нет потока тепла' : 'Газ расширяется'}
				</text>

				<!-- Полезная работа A (вправо на маховик) -->
				{#if !sim.stalled && sim.workWidth > 0}
					<line
						x1="154"
						y1="135"
						x2="206"
						y2="135"
						stroke="var(--w-accent)"
						stroke-width={sim.workWidth}
						opacity="0.75"
					/>
					<text x="180" y="118" fill="var(--w-accent)" font-size="9.5" font-weight="700" text-anchor="middle">
						Работа A ({sim.etaPct}%)
					</text>
				{/if}

				<!-- Маховик полезной работы (справа) -->
				<g transform="translate(242, 135)">
					<circle r="34" fill="var(--w-bg-btn)" stroke="var(--w-accent)" stroke-width="2" />
					<g transform="rotate({angle})">
						<line x1="-34" y1="0" x2="34" y2="0" stroke="var(--w-accent)" stroke-width="2.2" />
						<line x1="0" y1="-34" x2="0" y2="34" stroke="var(--w-accent)" stroke-width="2.2" />
					</g>
					<circle r="6" fill="var(--w-text-main)" />
				</g>

				<!-- Сброс остаточного тепла Q2 в холодильник (вниз) -->
				{#if !sim.stalled && sim.q2Width > 0.5}
					<line
						x1="104"
						y1="158"
						x2="104"
						y2="198"
						stroke="var(--w-accent-cold)"
						stroke-width={sim.q2Width}
						opacity="0.55"
					/>
					<text x="86" y="182" fill="var(--w-accent-cold)" font-size="9.5" font-weight="700" text-anchor="end">
						Q₂ ({100 - sim.etaPct}%)
					</text>
				{/if}

				<!-- Холодильник T2 (нижний блок) -->
				<rect
					x="34"
					y="198"
					width="140"
					height="34"
					rx="6"
					fill={t2 >= 500 ? 'var(--w-accent-err)' : 'var(--w-accent-cold)'}
					opacity="0.22"
					stroke={t2 >= 500 ? 'var(--w-accent-err)' : 'var(--w-accent-cold)'}
					stroke-width="1.5"
				/>
				<text x="104" y="219" fill="var(--w-text-main)" font-size="10.5" font-weight="700" text-anchor="middle">
					Холодильник T₂ = {t2} K
				</text>

				<text x="148" y="256" fill="var(--w-text-dim)" font-size="9.5" text-anchor="middle">
					{sim.stalled
						? 'Без холодильника (T₂ = T₁) работа невозможна'
						: `Часть тепла Q₂ (${100 - sim.etaPct}%) неизбежно уходит в холодильник`}
				</text>
			</g>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if sim.stalled}
				При <b>T₂ = T₁ = 600 K</b> перепада температур нет — так же, как нет перепада высот на затопленной плотине (<b>h₁ = h₂</b>). Максимальный КПД равен <b>0%</b>, двигатель стоит.
			{:else}
				При нагревателе <b>600 K</b> и холодильнике <b>{t2} K</b> идеальная машина превращает в работу максимум <b>{sim.etaPct}%</b> тепла, а остальные <b>{100 - sim.etaPct}%</b> обязана сбросить в холодильник.
			{/if}
		</span>
	</div>
</div>
