<script>
  import { onDestroy, onMount } from 'svelte';

  export let endTime;
  export let onExpire = () => {};
  export let endString = 'Times Up';
  let timeRemaining = 0;
  let over = true;
  let display = '';

  function pad(num, size) {
    num = num.toString();
    while (num.length < size) num = '0' + num;
    return num;
  }

  let hourDiv = 60 * 60 * 1000;
  function timeUntil(t2) {
    let t1 = new Date();
    return t2 * 1000 - t1.getTime();
  }
  //honestly, i don't remember how most of this works.
  let timer = () => {};
  let hoursDisplay;
  let minutesDisplay;
  let secondsDisplay;
  let milisecondsDisplay;
  onMount(() => {
    timer = setInterval(() => {
      timeRemaining = timeUntil(endTime);

      if (0 >= timeRemaining) {
        display = endString;
        clearInterval(timer);
        over = true;

        onExpire();
        return;
      } else {
        over = false;
      }
      let hours = Math.floor(timeRemaining / hourDiv);
      let minutesSeconds = timeRemaining - hours * hourDiv;
      let minutes = Math.floor(minutesSeconds / (60 * 1000));
      let secondsWithMili = (minutesSeconds - minutes * (60 * 1000)) / 1000;
      let seconds = Math.floor(secondsWithMili);
      let mili = Math.floor((secondsWithMili % 1) * 100);
      let miliString = String(mili);

      let hoursDisplaInter = pad(hours, 2);
      let minutesDisplayInter = pad(minutes, 2);
      let secondsDisplayInter = pad(seconds, 2);
      let milisecondsDisplayInter = pad(miliString, 2);
      if (hoursDisplay != hoursDisplaInter) {
        hoursDisplay = hoursDisplaInter;
      }
      if (minutesDisplay != minutesDisplayInter) {
        minutesDisplay = minutesDisplayInter;
      }

      if (secondsDisplay != secondsDisplayInter) {
        secondsDisplay = secondsDisplayInter;
      }

      if (milisecondsDisplay != milisecondsDisplayInter) {
        milisecondsDisplay = milisecondsDisplayInter;
      }

      display = `${pad(hours, 2)}:${pad(minutes, 2)}:${pad(seconds, 2)}.${pad(miliString, 2)}`;
    }, 50);
  });

  onDestroy(() => {
    over = false;
    clearInterval(timer);
  });
</script>

{#if !over}
  {hoursDisplay}:{minutesDisplay}:{secondsDisplay}:{milisecondsDisplay}
{:else}
  {endString}
{/if}
