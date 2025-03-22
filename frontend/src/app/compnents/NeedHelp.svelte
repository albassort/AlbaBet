<script>
  import SubmitForum from './constituent/SubmitForum.svelte';
  let categories = [
    'Forgot Password',
    'Forgot Email',
    'Forgot Username',
    'Deposit Issue',
    'Withdrawal Issue',
    'Concern',
    'Question',
    'Legal',
    'Bet Issue',
    'Feature Request',
    'Something Else',
  ];
</script>

<SubmitForum {categories} title="Need Help?" />

<style>
</style>
