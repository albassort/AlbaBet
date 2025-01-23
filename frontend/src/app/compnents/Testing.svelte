<script>
  import InputTextCriteria from './constituent/InputTextCriteria.svelte';
  export let popup;
  let criteria = {
    valid: false,
    options: [
      {
        text: 'Text must be 24 characters or longer!',
        result: false,
        func: (text) => {
          return text.length >= 13;
        },
      },
    ],
  };
</script>

<InputTextCriteria {criteria} placeholder="Testing" />

<style>
</style>
