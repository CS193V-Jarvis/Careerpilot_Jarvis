

Progress so far: Our team is developing a JARVIS stlye AI personalized assitant that helps users set goals that are personal, as well as scheduele commitments to keep themselves accountable as well as track and map out their progress. So far, 
1. We have had one person set up the shared repo for us which we all have been building on.
2. We have also had that same person build the main home screen which is an interactive HTML prototype which demonstrates the applications main interface and navigation, as a part of main so we could all build our individual sections within the broader home page.
3.  We began developing each of the six modules for different parts of a person's life. the six modules are  "Partner, Health, Money, Friends, Family, and Community, Mind and Meaning, and Work and Study". We will continue to improve these sections and features.
4.  We created issues for each new feature, and also pull requests to organize our development and keep track of task.
5.  Developed a git leaks security system that is used to check for leaks before commiting and pushing to github. Also added test cases with fake API key to make sure they actually work.


Weve learned how to collaborate effectively using git hubs, how to create issues, and create pull requests on github.  We also learned how to create branches for each feature .
Right now, users are able to switch between home pages and try out the features across our six modules. For instance, people can record fitness activities, monitor their financial targets, launch timed work blocks, or do guided meditations. Though, a few of these features still use mock data or fake agent responses for now, as we havent fully integrated database persistence or created secure user profiles yet.
 

Changes from your proposal:
  Changes from intial proposal:
  We went a completely different direction then from our intial proposal. Intially we were planning on creating little voice, a platform that would make it easier for kids to communicate their symtoms to adults before doctor appointments. However after reviewing the feedback from the proposal, we realized it would be to complicated to develop considering the implications with HIIPA. Our group ulitmately made the decison to pivot to JARVIS. This made out target audience focused more towards a general population rather than only pediatric patients. Now, instead of developing a soley helathcare focused platform, our platform uses an AI assitant to help (mainly young adults) with daily parts of their lives using six modules that users can customize based on their personal goals. 
   Because we changed our project idea, we also had to change our project week 8 goalsFor our first checkpoint we decided to focus on having an interactive prototype with each of the six modules formed, before moving to more advanced AI assistance and functionality. 


Problems and questions: What is slowing or stopping your progress? These are sometimes called blockers. Explain what you have tried and where you need help.
Technical architecture: I think what is slowing our progress is we want the app to eventually be on an app platform, and right now we are using vercel which is a webapp. Because we haven’t used app platform before, for now we are starting to work on vercel, we are curious if it will be difficult to convert this to a phone app format later, and wheter it can be used as both a phone app and web app. 
Project scope: Our product specification includes many different features, we are still deciding which features to prioritze given the time constraints of the constraints.
AI agent: we have figured out how to add an AI agent input feature, but it does not yet respond correctly to our input in the way we want to depending on the feature. 


Team contributions and next steps: What technical work has each person contributed? What are your priorities for Week 9, who is responsible for each, and how will you check that each task is complete?
Talia: Wrote the Progress MD file, create the health submodule including features such as setting fitness goals, tracking workouts throughout the week, inputting meals and returning an output as total nutritional value of meals logged(these are placeholder values for now) once we integrate database, each person’s unique data will be stored and saved. Also includes a feature where user cna input hour they went to bed and hour they wake up to track sleep progress. Can also set a reminder 30 minutes before bed, to start winding down.  Also Implemented gitleaks  pre git commit and push hooks and tested using a fake API key and also for Github Actions workflow. Wrote two issues for alex, resolved through PR. Wrote one issue for my self which was also approved through PR.

Esther: Created the initial HTML interactive prototype and main page setups including the today pages which features any action items or tasks immediate to the user. The planning page, which goes over any scheduled events in a calendar format for the week.  The Areas, page which holds the 6 modules that can be opened up to enter information specific to the tag.  The People page in which other members connected to the app can collaborate and make plans with eachother.  And finally the review page, where you can check off tasks, or decline them, keeping users accountable. Esther also  developed the product specification and outlined the products main features.

Alex: build up the money module feature, which helps users track their finances, set saving goals, and manage subscriptions,  as well as learn basical financial concepts. It also includes shared saving goals and AI assisted financial planning.  Alex also built up the Mind and meaning tracking module feature  which contains guided meditations, journalingh as well as mood checkins and personlaized insights which are based on sleep and some exercise features. He also added safety features which direct users to additional support when health concerns arise.  Wrote two issues for Emelina and one issue for Talia, which were approved through pull request. Alex also wrote up the readme.MD file.


Emelina: Emelina wrote the wrote the Technical MD file.  Developed the Work and study module which helps users improve productivity through timed focused sessions as well as helps users organzie their tasks and monitor their progress on these tasks. Has a  features that enables small breaks throughout work sessions, and an  “I am still stuck feature” which helps to break larger tasks into smaller ones.  It also includes job tracking status and drafts of follow up emails to send out to employers. Emeilina also developed the friends and family module section. This section helps users maintain friendships and schedule calls. An additional feature helps the user to remember their friends birthdays.  Additionally, the module has a feature to help find nearby activities that can be done with others, and it also has a management feature which helps user manage their volunteer commitments. 

Main goal for week 9:
 Our main goal for week 9 is to get the site connected to a data base where users can login and we would begin implementing secure user accounts.  We also need to get the site on vercel as an initial step. Next we need to connect the AI agent to all the modules and ensure the agent is responding to messages correctly. This will probably take the most time to refine. We also will do significant work for each module, focusing on UI and UX design, to make it more user friendly. We also plan to add in the submodules for each module which is outlined in our product spec file. We also plan to get the site connected to a data base where users can login and we would begin implementing secure user accounts. 
Talia: 
Continue testing and improving the health module, ensure that once data base is created, nutrional information is inputted accruately. Verify that the features work with different user inputs. Ensure that the AI agent is responding correctly to health related prompts and tagging output as health related.
Web deployment and functionality: Develop application on vercel.

Alex: Contiune working on testing and improving the Mind and Money to modules, and verify that savings, tracking, budgeting, and the guided meditations features are all working correctly.  Test different user inputs and ensure features function correctly. 
Database integration: Set up Neon database

Emelina: Continue working on the Work and Study and Friends, Family and Commuinty modules. Verify that focus sessions, task tracking, social planning and reminders all function correctly when users are switched as well as test different inputs to make sure it all functions correctly.
User authentication and security: implement secure login, account creation, and logout. 

Esther: Continue working on the Relationships feature, including implementing date night features, and activities. 
–  Improve the overall funcrtionally of the AI agent and ensure it answers in an expected way to users. Add safe guards to the AI agent to reduce user harm. 

We will tell each task is complete by keeping up good engineering pracies. For each task, we will assign an issue on github to eachother or ourselves. The issue will that have to be resolved through an approved pull request which will need to be approved by another team member in the group.


