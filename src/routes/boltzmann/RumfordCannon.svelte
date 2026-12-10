<script>
	import '#lib/styles/widget.scss';

	// Режим теории: 'motion' (опыт Румфорда: работа -> тепло) | 'caloric' (гипотеза теплорода-губки)
	let theory = $state('motion');

	// Время опыта в минутах (от 0 до 180 мин; в реальном опыте закипело на 150-й минуте)
	let minutes = $state(0);
	let isPlaying = $state(false);

	const W = 640;
	const H = 290;
	const BOIL_MIN = 150; // 2 часа 30 минут
	const BUBBLE_X = [20, 40, 60, 80, 100, 120, 140, 160];

	let sim = $derived.by(() => {
		const turns = Math.round(minutes * 32); // 32 оборота в минуту
		const angle = (minutes * 36) % 360;
		const wallShift = (angle / 360) * 24;
		const stripeY = Math.sin((angle * Math.PI) / 180) * 22;

		const bubbles = BUBBLE_X.map((bx, i) => {
			const shift = (minutes * 7 + i * 19) % 40;
			return {
				bx,
				cy: 135 - shift * 2.6,
				r: 3 + (i % 3),
				opacity: 1 - shift / 42,
				steamQ: 8 - (shift % 10)
			};
		});

		if (theory === 'motion') {
			// Линейный рост температуры от 15 °C до 100 °C к 150-й минуте, далее плато кипения
			const temp = Math.min(100, 15 + (minutes / BOIL_MIN) * 85);
			const isBoiling = minutes >= BOIL_MIN;
			const shavings = Math.round((minutes / BOIL_MIN) * 270); // всего ~270 г пыли за 2.5 часа
			const heatProgress = (temp - 15) / 85;
			const barH = 14 + heatProgress * 142;

			return {
				temp,
				isBoiling,
				turns,
				shavings,
				heatProgress,
				caloricLeft: 100,
				wallShift,
				stripeY,
				barH,
				bubbles
			};
		} else {
			// В модели «теплородной губки» запас жидкости в стружке исчерпывается к 45-й минуте
			const caloricUsed = Math.min(1, minutes / 45);
			const temp = 15 + caloricUsed * 33; // максимум до 48 °C, пока «губка не высохла»
			const shavings = Math.round(caloricUsed * 1200);
			const heatProgress = (temp - 15) / 85;
			const barH = 14 + heatProgress * 142;

			return {
				temp,
				isBoiling: false,
				turns,
				shavings,
				heatProgress,
				caloricLeft: Math.round((1 - caloricUsed) * 100),
				wallShift,
				stripeY,
				barH,
				bubbles
			};
		}
	});

	function switchTheory(nextTheory) {
		isPlaying = false;
		theory = nextTheory;
		minutes = 0;
	}

	function togglePlay() {
		if (isPlaying) {
			isPlaying = false;
			return;
		}
		if (minutes >= 180) minutes = 0;
		isPlaying = true;

		let last = performance.now();
		function tick(now) {
			const dt = now - last;
			last = now;
			// 180 минут опыта проигрываются за ~4.5 секунды
			minutes = Math.min(180, minutes + (dt / 1000) * 40);

			if (minutes < 180 && isPlaying) {
				requestAnimationFrame(tick);
			} else {
				isPlaying = false;
			}
		}
		requestAnimationFrame(tick);
	}

	function reset() {
		isPlaying = false;
		minutes = 0;
	}
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				class="z-widget-btn"
				class:active={theory === 'motion'}
				onclick={() => switchTheory('motion')}
			>
				⚙️ Опыт Румфорда (движение)
			</button>
			<button
				class="z-widget-btn"
				class:active={theory === 'caloric'}
				onclick={() => switchTheory('caloric')}
			>
				🧽 Теория «теплорода»
			</button>
		</div>

		<div class="z-widget-group">
			<button class="z-widget-btn play-btn" onclick={togglePlay}>
				{isPlaying ? '⏸ Пауза' : minutes >= 180 ? '↻ Сначала' : '▶ Запустить лошадей'}
			</button>
			<button class="z-widget-btn" onclick={reset}>Сброс</button>
		</div>

		<label class="z-widget-group">
			<span class="z-widget-label">Время: {Math.round(minutes)} мин</span>
			<input
				type="range"
				min="0"
				max="180"
				step="1"
				bind:value={minutes}
				oninput={() => (isPlaying = false)}
			/>
		</label>
	</div>

	<div class="z-widget-stage">
		<svg viewBox="0 0 {W} {H}" class="z-widget-svg">
			<defs>
				<linearGradient id="rumfordWater" x1="0" y1="0" x2="0" y2="1">
					<stop
						offset="0%"
						stop-color={sim.heatProgress > 0.6 ? 'var(--w-accent-err)' : 'var(--w-accent-cold)'}
						stop-opacity={0.28 + sim.heatProgress * 0.25}
					/>
					<stop
						offset="100%"
						stop-color={sim.heatProgress > 0.6 ? 'var(--w-accent)' : 'var(--w-accent-cold)'}
						stop-opacity="0.12"
					/>
				</linearGradient>
			</defs>

			<!-- Верхняя плашка телеметрии -->
			<g transform="translate(16, 14)">
				<rect x="0" y="0" width="336" height="52" rx="6" fill="var(--w-bg-card)" stroke="var(--w-border-control)" />
				<text x="12" y="20" fill="var(--w-text-main)" font-size="11.5" font-weight="700">
					Обороты пушки: {sim.turns.toLocaleString('ru-RU')} (32 об/мин)
				</text>
				<text x="12" y="39" fill="var(--w-text-muted)" font-size="10.5">
					Стружки снято: {sim.shavings} г · {theory === 'motion' ? 'Тупое сверло в дне жерла' : `Запас «теплорода»: ${sim.caloricLeft}%`}
				</text>
			</g>

			<!-- СЛЕВА: Неподвижное сверло («треугольник на палочке») + вращающаяся П-образная пушка -->
			<g transform="translate(16, 174)">
				<!-- П-образный разрез ствола пушки (открыт налево) -->
				<path
					d="M 55,-50 L 295,-50 L 295,50 L 55,50 L 55,22 L 245,22 L 245,-22 L 55,-22 Z"
					fill="var(--w-bg-btn)"
					stroke={sim.heatProgress > 0.5 ? 'var(--w-accent)' : 'var(--w-text-muted)'}
					stroke-width="2"
				/>

				<!-- Полосы вращения на верхней и нижней стенках ствола -->
				<line
					x1={68 + sim.wallShift}
					y1="-36"
					x2="282"
					y2="-36"
					stroke="var(--w-text-dim)"
					stroke-width="1.5"
					stroke-dasharray="8 6"
				/>
				<line
					x1={68 + sim.wallShift}
					y1="36"
					x2="282"
					y2="36"
					stroke="var(--w-text-dim)"
					stroke-width="1.5"
					stroke-dasharray="8 6"
				/>

				<text x="165" y="-32" fill="var(--w-text-main)" font-size="9.5" font-weight="700" text-anchor="middle">
					СТВОЛ ПУШКИ (вращают 2 лошади)
				</text>

				<!-- Неподвижное сверло внутри жерла (слева направо до дна x=245) -->
				<!-- Палочка (борштанга) -->
				<rect x="0" y="-6" width="218" height="12" fill="var(--w-text-muted)" />
				<!-- Треугольник (режущая головка, упёртая в дно жерла x=245) -->
				<polygon
					points="218,-15 245,0 218,15"
					fill="var(--w-accent-err)"
					stroke="var(--w-text-main)"
					stroke-width="1"
				/>
				<text x="115" y="15" fill="var(--w-text-dim)" font-size="9" text-anchor="middle">
					Неподвижное тупое сверло
				</text>

				<!-- Очаг трения в дне жерла (x=245) -->
				{#if minutes > 0 && (theory === 'motion' || sim.caloricLeft > 0)}
					<circle
						cx="245"
						cy="0"
						r={13 + Math.sin(minutes) * 2.5}
						fill="var(--w-accent-err)"
						opacity={0.3 + sim.heatProgress * 0.5}
					/>
				{/if}

				<!-- Шейка от дна пушки (x=295) к правому цилиндрику (x=355) -->
				<rect
					x="295"
					y="-12"
					width="62"
					height="24"
					fill="var(--w-border-control)"
					stroke="var(--w-text-muted)"
					stroke-width="1.4"
				/>
				<!-- Поток тепла по шейке (стрелочки при нагреве) -->
				{#if minutes > 0 && (theory === 'motion' || sim.caloricLeft > 0)}
					<path
						d="M 272,0 L 346,0"
						stroke="var(--w-accent-err)"
						stroke-width="2"
						stroke-dasharray="5 4"
						opacity={0.4 + sim.heatProgress * 0.6}
					/>
				{/if}
				<text x="323" y="-19" fill="var(--w-text-dim)" font-size="9" text-anchor="middle">
					Шейка
				</text>
			</g>

			<!-- СПРАВА: Короткая ванна с водой вокруг глухого цилиндрика (справа ничего нет) -->
			<g transform="translate(352, 96)">
				<!-- Вода внутри компактной ванны -->
				<rect x="6" y="24" width="148" height="128" rx="3" fill="url(#rumfordWater)" />
				<line x1="6" y1="24" x2="154" y2="24" stroke="var(--w-accent-cold)" stroke-width="1.4" opacity="0.7" />

				<!-- Стенки дубового ящика-ванны (слева сальник на шейке, справа глухая стенка) -->
				<path
					d="M 0,10 L 0,156 L 160,156 L 160,10"
					fill="none"
					stroke="var(--w-text-muted)"
					stroke-width="4"
				/>
				<!-- Сальник слева на входе шейки -->
				<rect x="-4" y="62" width="8" height="32" rx="2" fill="var(--w-text-main)" />

				<text x="80" y="174" fill="var(--w-text-dim)" font-size="9.5" text-anchor="middle">
					Ванна с водой (8,2 л)
				</text>

				<!-- Короткий глухой бронзовый цилиндрик внутри воды -->
				<g transform="translate(68, 78)">
					<rect
						x="-50"
						y="-34"
						width="100"
						height="68"
						rx="6"
						fill="var(--w-bg-btn)"
						stroke={sim.heatProgress > 0.5 ? 'var(--w-accent)' : 'var(--w-border-control)'}
						stroke-width="2.2"
					/>

					<!-- Индикатор теплорода в режиме «губки» -->
					{#if theory === 'caloric'}
						<rect
							x="-44"
							y="-28"
							width={88 * (sim.caloricLeft / 100)}
							height="56"
							rx="3"
							fill="var(--w-accent)"
							opacity="0.35"
						/>
					{/if}

					<!-- Полосы вращения на цилиндрике -->
					<line x1="-44" y1={sim.stripeY} x2="44" y2={sim.stripeY} stroke="var(--w-text-dim)" stroke-width="1.5" stroke-dasharray="6 4" />
					<text x="0" y="-2" fill="var(--w-text-main)" font-size="10" font-weight="700" text-anchor="middle">
						ЦИЛИНДР
					</text>
					<text x="0" y="11" fill="var(--w-text-muted)" font-size="8.5" text-anchor="middle">
						Ø 20 × 25 см
					</text>
				</g>

				<!-- Пузырьки кипения и пар при T = 100 °C -->
				{#if sim.isBoiling}
					{#each sim.bubbles as b}
						<circle
							cx={b.bx}
							cy={b.cy}
							r={b.r}
							fill="none"
							stroke="var(--w-text-main)"
							stroke-width="1.3"
							opacity={b.opacity}
						/>
						<path
							d="M {b.bx},20 Q {b.bx - 6},{b.steamQ} {b.bx},-4"
							fill="none"
							stroke="var(--w-text-main)"
							stroke-width="1.4"
							opacity="0.55"
						/>
					{/each}
					<rect x="-8" y="-6" width="176" height="22" rx="4" fill="var(--w-accent-err)" />
					<text x="80" y="9" fill="#fff" font-size="10.5" font-weight="700" text-anchor="middle">
						ВОДА ЗАКИПЕЛА БЕЗ ОГНЯ!
					</text>
				{/if}
			</g>

			<!-- Термометр справа -->
			<g transform="translate(575, 42)">
				<rect x="-14" y="0" width="28" height="190" rx="14" fill="var(--w-bg-card)" stroke="var(--w-border-control)" stroke-width="1.5" />
				<!-- Шкала -->
				<line x1="-6" y1="24" x2="6" y2="24" stroke="var(--w-accent-err)" stroke-width="1.5" />
				<text x="-18" y="28" fill="var(--w-accent-err)" font-size="9.5" font-weight="700" text-anchor="end">100°</text>

				<line x1="-6" y1="95" x2="6" y2="95" stroke="var(--w-text-dim)" stroke-width="1" />
				<text x="-18" y="99" fill="var(--w-text-dim)" font-size="9" text-anchor="end">50°</text>

				<line x1="-6" y1="166" x2="6" y2="166" stroke="var(--w-accent-cold)" stroke-width="1" />
				<text x="-18" y="170" fill="var(--w-accent-cold)" font-size="9" text-anchor="end">15°</text>

				<!-- Столбик ртути/спирта -->
				<rect
					x="-5"
					y={180 - sim.barH}
					width="10"
					height={sim.barH}
					rx="5"
					fill={sim.isBoiling ? 'var(--w-accent-err)' : 'var(--w-accent)'}
				/>
				<circle cx="0" cy="182" r="9" fill={sim.isBoiling ? 'var(--w-accent-err)' : 'var(--w-accent)'} />

				<text x="0" y="212" fill="var(--w-text-main)" font-size="12" font-weight="700" text-anchor="middle">
					{sim.temp.toFixed(0)} °C
				</text>
			</g>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if theory === 'motion'}
				{#if sim.isBoiling}
					Прошло <b>{Math.round(minutes)} мин</b> ({sim.turns.toLocaleString('ru-RU')} оборотов). Тепло от трения в дне жерла перетекло по шейке в цилиндр — вода кипит при <b>100 °C</b>!
				{:else}
					Тупое сверло трётся о дно жерла пушки, а тепло по шейке уходит в цилиндрик внутри ванны. За <b>{Math.round(minutes)} мин</b> вода нагрелась до <b>{sim.temp.toFixed(0)} °C</b>.
				{/if}
			{:else}
				В модели <b>«теплорода»</b> металл — это губка с конечным запасом тепловой жидкости. К 45-й минуте вся стружка выжата, «губка» высохла на <b>48 °C</b> — закипеть вода здесь не может в принципе.
			{/if}
		</span>
	</div>
</div>
